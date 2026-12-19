package main

import (
	"context"
	"errors"
	"fmt"
	"log/syslog"
	"net/netip"
	"os"
	"os/exec"
	"os/user"
	"strconv"
	"strings"
	"syscall"
	"time"

	"github.com/vishvananda/netlink"
	"golang.org/x/sys/unix"
)

func localAddresses() ([]address, error) {
	link, err := netlink.LinkByName(iface)
	if err != nil {
		return nil, err
	}
	rows, err := netlink.AddrList(link, netlink.FAMILY_V6)
	if err != nil {
		return nil, err
	}
	var result []address
	for _, row := range rows {
		if row.IPNet == nil {
			return nil, errors.New("incomplete netlink address")
		}
		addr, ok := netip.AddrFromSlice(row.IP)
		if !ok {
			return nil, errors.New("invalid netlink address")
		}
		mask, _ := row.Mask.Size()
		preferred := row.Flags&(unix.IFA_F_TENTATIVE|unix.IFA_F_DADFAILED|unix.IFA_F_DEPRECATED|unix.IFA_F_OPTIMISTIC) == 0 && row.ValidLft != 0 && row.PreferedLft != 0
		result = append(result, address{netip.PrefixFrom(addr, mask), preferred})
	}
	return result, nil
}

func readRule(ctx context.Context) (netip.Addr, error) {
	query := func(op string, tokens ...string) (string, error) {
		args := append([]string{op, "policy", "prefix-list6", "PUBLIC-IPV6", "rule"}, tokens...)
		out, err := exec.CommandContext(ctx, "/bin/cli-shell-api", args...).Output()
		return strings.Trim(strings.TrimSpace(string(out)), "'\""), err
	}
	guard, err := query("returnActiveValue", "100", "action")
	if err != nil || guard != "deny" {
		return netip.Addr{}, errors.New("PUBLIC-IPV6 deny guard unavailable")
	}
	if _, err := query("existsActive", "10"); err != nil {
		var e *exec.ExitError
		if errors.As(err, &e) && e.ExitCode() == 1 {
			return netip.Addr{}, nil
		}
		return netip.Addr{}, err
	}
	raw, err := query("returnActiveValue", "10", "prefix")
	if err != nil {
		return netip.Addr{}, err
	}
	p, err := netip.ParsePrefix(raw)
	if err != nil || p.Bits() != 128 {
		return netip.Addr{}, errors.New("invalid managed prefix")
	}
	return p.Addr(), nil
}

const session = `
source /opt/vyatta/etc/functions/script-template || exit 1
configure || exit 1
trap 'discard >/dev/null 2>&1 || true; exit 1' HUP INT TERM
if [ -n "$1" ]; then
  set policy prefix-list6 PUBLIC-IPV6 rule 10 prefix "$1" &&
  set policy prefix-list6 PUBLIC-IPV6 rule 10 action permit || { discard; exit 1; }
else
  delete policy prefix-list6 PUBLIC-IPV6 rule 10 || { discard; exit 1; }
fi
commit || { discard; exit 1; }
exit 0
`

func router(ctx context.Context) (err error) {
	defer func() {
		if err != nil {
			if w, e := syslog.New(syslog.LOG_ERR|syslog.LOG_DAEMON, "ipv6-pd-sync"); e == nil {
				defer w.Close()
				_ = w.Err(err.Error())
			}
		}
	}()
	lock, err := os.OpenFile("/run/lock/v6plus-prefix-watch.lock", os.O_CREATE|os.O_WRONLY|unix.O_NOFOLLOW, 0600)
	if err != nil {
		return err
	}
	defer lock.Close()
	if err = unix.Flock(int(lock.Fd()), unix.LOCK_EX|unix.LOCK_NB); errors.Is(err, unix.EWOULDBLOCK) {
		return nil
	} else if err != nil {
		return err
	}
	ctx, cancel := context.WithTimeout(ctx, 45*time.Second)
	defer cancel()
	if exec.CommandContext(ctx, "/usr/bin/systemctl", "is-active", "--quiet", "commit-confirm.timer").Run() == nil {
		return nil
	}
	addrs, err := localAddresses()
	if err != nil {
		return err
	}
	current, err := readRule(ctx)
	if err != nil {
		return err
	}
	next := selectGateway(addrs, current)
	if next == current {
		return nil
	}
	target := ""
	if next.IsValid() {
		target = netip.PrefixFrom(next, 128).String()
	}
	group, err := user.LookupGroup("vyattacfg")
	if err != nil {
		return err
	}
	gid, err := strconv.ParseUint(group.Gid, 10, 32)
	if err != nil {
		return err
	}
	cmd := exec.CommandContext(ctx, "/bin/vbash", "-c", session, "ipv6-pd-sync", target)
	cmd.SysProcAttr = &syscall.SysProcAttr{Credential: &syscall.Credential{Uid: uint32(os.Geteuid()), Gid: uint32(gid), NoSetGroups: true}}
	if err := cmd.Run(); err != nil {
		return fmt.Errorf("VyOS prefix commit: %w", err)
	}
	active, err := readRule(ctx)
	if err != nil {
		return err
	}
	if active != next {
		return errors.New("VyOS did not install the expected prefix")
	}
	return nil
}
