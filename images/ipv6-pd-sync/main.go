package main

import (
	"context"
	"encoding/binary"
	"errors"
	"log/slog"
	"net/netip"
	"os"
	"os/signal"
	"syscall"
)

const iface = "dum90"

type address struct {
	prefix    netip.Prefix
	preferred bool
}

func gateway(a address) netip.Addr {
	if !a.preferred || a.prefix.Bits() != 64 || !a.prefix.Addr().Is6() {
		return netip.Addr{}
	}
	b := a.prefix.Addr().As16()
	if b[0]&0xe0 != 0x20 || b[7] != 0xf0 || binary.BigEndian.Uint64(b[8:]) != 1 {
		return netip.Addr{}
	}
	binary.BigEndian.PutUint64(b[8:], 0x443)
	return netip.AddrFrom16(b)
}

func selectGateway(addrs []address, current netip.Addr) netip.Addr {
	var first netip.Addr
	var multiple, keep bool
	for _, a := range addrs {
		next := gateway(a)
		if !next.IsValid() {
			continue
		}
		if next == current {
			keep = true
		}
		if !first.IsValid() {
			first = next
		}
		if first != next {
			multiple = true
		}
	}
	if multiple {
		if keep {
			return current
		}
		return netip.Addr{}
	}
	return first
}

func run(ctx context.Context) error {
	if len(os.Args) == 2 {
		switch os.Args[1] {
		case "router":
			return router(ctx)
		case "controller":
			return controller(ctx)
		}
	}
	return errors.New("usage: ipv6-pd-sync router|controller")
}
func main() {
	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()
	if err := run(ctx); err != nil {
		slog.Error("PD synchronization stopped", "error", err)
		os.Exit(1)
	}
}
