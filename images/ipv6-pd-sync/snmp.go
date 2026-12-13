package main

import (
	"context"
	"errors"
	"fmt"
	"net/netip"
	"os"
	"strconv"
	"strings"
	"time"

	"github.com/gosnmp/gosnmp"
)

const (
	ifName       = ".1.3.6.1.2.1.31.1.1.1.1"
	ipIfIndex    = ".1.3.6.1.2.1.4.34.1.3"
	ipPrefix     = ".1.3.6.1.2.1.4.34.1.5"
	ipStatus     = ".1.3.6.1.2.1.4.34.1.7"
	prefixOrigin = ".1.3.6.1.2.1.4.32.1.5"
)

type agent interface {
	BulkWalkAll(string) ([]gosnmp.SnmpPDU, error)
	Get([]string) (*gosnmp.SnmpPacket, error)
}

func readAddresses(ctx context.Context) ([]address, error) {
	auth, priv := os.Getenv("SNMP_AUTH"), os.Getenv("SNMP_PRIVACY")
	if len(auth) < 8 || len(priv) < 8 {
		return nil, errors.New("missing SNMP authentication or privacy key")
	}
	s := &gosnmp.GoSNMP{Target: "192.168.0.1", Port: 161, Transport: "udp", Version: gosnmp.Version3, Context: ctx, Timeout: 5 * time.Second, Retries: 0, MaxRepetitions: 20,
		SecurityModel: gosnmp.UserSecurityModel, MsgFlags: gosnmp.AuthPriv, SecurityParameters: &gosnmp.UsmSecurityParameters{
			UserName: "pd-sync", AuthenticationProtocol: gosnmp.SHA, AuthenticationPassphrase: auth, PrivacyProtocol: gosnmp.AES, PrivacyPassphrase: priv}}
	if err := s.Connect(); err != nil {
		return nil, err
	}
	defer s.Conn.Close()
	return walkAddresses(s)
}

func octets(suffix string) (netip.Addr, error) {
	var b [16]byte
	parts := strings.Split(suffix, ".")
	if len(parts) != len(b) {
		return netip.Addr{}, errors.New("invalid IPv6 index")
	}
	for i, part := range parts {
		n, err := strconv.ParseUint(part, 10, 8)
		if err != nil {
			return netip.Addr{}, err
		}
		b[i] = byte(n)
	}
	return netip.AddrFrom16(b), nil
}

func prefixLength(oid string, idx int, a netip.Addr) (int, error) {
	base := prefixOrigin + "." + strconv.Itoa(idx) + ".2.16."
	suffix, ok := strings.CutPrefix(oid, base)
	if !ok {
		return 0, errors.New("unresolved or wrong-interface IP-MIB prefix reference")
	}
	i := strings.LastIndexByte(suffix, '.')
	if i < 0 {
		return 0, errors.New("invalid prefix reference")
	}
	mask, err := strconv.Atoi(suffix[i+1:])
	if err != nil || mask < 0 || mask > 128 {
		return 0, errors.New("invalid prefix length")
	}
	network, err := octets(suffix[:i])
	if err != nil || netip.PrefixFrom(a, mask).Masked().Addr() != network {
		return 0, errors.New("inconsistent prefix reference")
	}
	return mask, nil
}

func walkAddresses(s agent) ([]address, error) {
	names, err := s.BulkWalkAll(ifName)
	if err != nil {
		return nil, err
	}
	idx := 0
	for _, row := range names {
		name, ok := row.Value.([]byte)
		if !ok || string(name) != iface {
			continue
		}
		id, err := strconv.Atoi(strings.TrimPrefix(row.Name, ifName+"."))
		if err != nil || id <= 0 || idx != 0 {
			return nil, errors.New("ambiguous dummy interface")
		}
		idx = id
	}
	if idx == 0 {
		return nil, errors.New("dum90 is not visible in IF-MIB")
	}
	rows, err := s.BulkWalkAll(ipIfIndex)
	if err != nil {
		return nil, err
	}
	if len(rows) == 0 {
		return nil, errors.New("IP-MIB is not visible")
	}
	var result []address
	for _, row := range rows {
		id, ok := row.Value.(int)
		if !ok {
			return nil, errors.New("invalid IP-MIB interface index")
		}
		if id != idx {
			continue
		}
		suffix, ok := strings.CutPrefix(row.Name, ipIfIndex+".2.16.")
		if !ok {
			continue
		}
		a, err := octets(suffix)
		if err != nil {
			return nil, err
		}
		if !gateway(address{netip.PrefixFrom(a, 64), true}).IsValid() {
			continue
		}
		oids := []string{ipPrefix + ".2.16." + suffix, ipStatus + ".2.16." + suffix, ipIfIndex + ".2.16." + suffix}
		packet, err := s.Get(oids)
		if err != nil {
			return nil, err
		}
		if packet == nil || packet.Error != gosnmp.NoError || len(packet.Variables) != len(oids) {
			return nil, errors.New("incomplete address metadata")
		}
		for i, v := range packet.Variables {
			if v.Name != oids[i] {
				return nil, errors.New("inconsistent address metadata")
			}
		}
		ptr, ok := packet.Variables[0].Value.(string)
		status, ok2 := packet.Variables[1].Value.(int)
		if !ok || !ok2 || packet.Variables[2].Value != idx || status < 1 || status > 8 || status == 5 {
			return nil, errors.New("unreliable IP-MIB address state")
		}
		mask, err := prefixLength(ptr, idx, a)
		if err != nil {
			return nil, fmt.Errorf("IP-MIB: %w", err)
		}
		result = append(result, address{netip.PrefixFrom(a, mask), status == 1})
	}
	return result, nil
}
