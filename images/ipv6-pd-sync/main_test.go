package main

import (
	"context"
	"errors"
	"net/netip"
	"testing"

	"github.com/gosnmp/gosnmp"
	apierrors "k8s.io/apimachinery/pkg/api/errors"
	"k8s.io/apimachinery/pkg/apis/meta/v1/unstructured"
	"sigs.k8s.io/controller-runtime/pkg/client"
	"sigs.k8s.io/controller-runtime/pkg/client/fake"
)

func preferred(s string) address { return address{netip.MustParsePrefix(s), true} }

func TestSelection(t *testing.T) {
	a := preferred("2001:db8:1:f0::1/64")
	b := preferred("2001:db8:2:f0::1/64")
	previous := netip.MustParseAddr("2001:db8:1:f0::443")
	for _, tc := range []struct {
		name          string
		rows          []address
		current, want netip.Addr
	}{
		{"first", []address{a}, netip.Addr{}, previous},
		{"duplicate", []address{a, a}, netip.Addr{}, previous},
		{"renumber", []address{b}, previous, netip.MustParseAddr("2001:db8:2:f0::443")},
		{"ambiguous", []address{b, a}, netip.Addr{}, netip.Addr{}},
		{"keep", []address{b, a}, previous, previous},
		{"no-prefix", nil, previous, netip.Addr{}},
		{"expired", []address{{a.prefix, false}}, previous, netip.Addr{}},
		{"wrong-source", []address{preferred("fd00:0:0:f0::1/64"), preferred("2001:db8:1:1::1/64"), preferred("2001:db8:1:f0::2/64"), preferred("2001:db8:1:f0::1/56"), preferred("192.0.2.1/24")}, previous, netip.Addr{}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			if got := selectGateway(tc.rows, tc.current); got != tc.want {
				t.Fatalf("selected %s, want %s", got, tc.want)
			}
		})
	}
}

func TestPoolLifecycle(t *testing.T) {
	c := fake.NewClientBuilder().Build()
	ctx := context.Background()
	a := preferred("2001:db8:1:f0::1/64")
	b := preferred("2001:db8:2:f0::1/64")
	key := client.ObjectKey{Name: poolName}
	if changed, active, err := reconcile(ctx, c, nil); err != nil || changed || active {
		t.Fatalf("initial absence: changed %v, active %v, error %v", changed, active, err)
	}
	if err := c.Get(ctx, key, newPool()); !apierrors.IsNotFound(err) {
		t.Fatalf("expected no pool before the first prefix, got %v", err)
	}
	for _, tc := range []struct {
		rows            []address
		changed, active bool
		want            netip.Addr
	}{
		{[]address{a}, true, true, gateway(a)},
		{[]address{a, b}, false, true, gateway(a)},
		{[]address{b}, true, true, gateway(b)},
		{nil, true, false, netip.Addr{}},
		{nil, false, false, netip.Addr{}},
		{[]address{a, b}, false, false, netip.Addr{}},
		{[]address{b}, true, true, gateway(b)},
		{[]address{{b.prefix, false}}, true, false, netip.Addr{}},
		{[]address{a}, true, true, gateway(a)},
	} {
		changed, active, err := reconcile(ctx, c, tc.rows)
		if err != nil || changed != tc.changed || active != tc.active {
			t.Fatalf("reconcile: changed %v, active %v, error %v; want %v", changed, active, err, tc)
		}
		p := newPool()
		if err := c.Get(ctx, key, p); err != nil {
			t.Fatal(err)
		}
		got, err := installed(p)
		if err != nil || got != tc.want {
			t.Fatalf("pool %v %v, want %v", got, err, tc.want)
		}
		stopped, _, err := unstructured.NestedBool(p.Object, "spec", "disabled")
		if err != nil || stopped == tc.active {
			t.Fatalf("disabled %v, error %v", stopped, err)
		}
	}
}

func TestWithdrawLegacyDisabledPool(t *testing.T) {
	c := fake.NewClientBuilder().Build()
	ctx := context.Background()
	a := preferred("2001:db8:1:f0::1/64")
	if _, _, err := reconcile(ctx, c, []address{a}); err != nil {
		t.Fatal(err)
	}
	p := newPool()
	key := client.ObjectKey{Name: poolName}
	if err := c.Get(ctx, key, p); err != nil {
		t.Fatal(err)
	}
	if err := unstructured.SetNestedField(p.Object, true, "spec", "disabled"); err != nil {
		t.Fatal(err)
	}
	if err := c.Update(ctx, p); err != nil {
		t.Fatal(err)
	}
	if changed, active, err := reconcile(ctx, c, nil); err != nil || !changed || active {
		t.Fatalf("legacy withdrawal: changed %v, active %v, error %v", changed, active, err)
	}
	if err := c.Get(ctx, key, p); err != nil {
		t.Fatal(err)
	}
	if blocks, ok, err := unstructured.NestedSlice(p.Object, "spec", "blocks"); err != nil || !ok || len(blocks) != 0 {
		t.Fatalf("expected an empty block list, got %v, error %v", blocks, err)
	}
}

type stubAgent struct {
	status int
	fail   bool
}

const suffix = ".2.16.32.1.13.184.0.1.0.240.0.0.0.0.0.0.0.1"

func (s stubAgent) BulkWalkAll(oid string) ([]gosnmp.SnmpPDU, error) {
	switch oid {
	case ifName:
		return []gosnmp.SnmpPDU{{Name: ifName + ".9", Value: []byte("dum90")}}, nil
	case ipIfIndex:
		return []gosnmp.SnmpPDU{{Name: ipIfIndex + suffix, Value: 9}}, nil
	default:
		return nil, errors.New("unexpected walk")
	}
}
func (s stubAgent) Get(oids []string) (*gosnmp.SnmpPacket, error) {
	if s.fail {
		return nil, errors.New("timeout")
	}
	return &gosnmp.SnmpPacket{Variables: []gosnmp.SnmpPDU{
		{Name: oids[0], Value: prefixOrigin + ".9.2.16.32.1.13.184.0.1.0.240.0.0.0.0.0.0.0.0.64"},
		{Name: oids[1], Value: s.status},
		{Name: oids[2], Value: 9},
	}}, nil
}
func TestSNMP(t *testing.T) {
	for _, status := range []int{1, 2, 3, 6, 7, 8} {
		rows, err := walkAddresses(stubAgent{status: status})
		if err != nil {
			t.Fatal(err)
		}
		if valid := selectGateway(rows, netip.Addr{}).IsValid(); valid != (status == 1) {
			t.Fatalf("status %d accepted %v", status, valid)
		}
	}
	if _, err := walkAddresses(stubAgent{fail: true}); err == nil {
		t.Fatal("missing response is not proof of withdrawal")
	}
	if _, err := prefixLength(".0.0", 9, netip.MustParseAddr("2001:db8:1:f0::1")); err == nil {
		t.Fatal("invalid prefix reference must not be trusted")
	}
}
