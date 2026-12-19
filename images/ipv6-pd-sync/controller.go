package main

import (
	"context"
	"errors"
	"log/slog"
	"net/http"
	"net/netip"
	"time"

	"github.com/prometheus/client_golang/prometheus"
	"github.com/prometheus/client_golang/prometheus/promhttp"
	apierrors "k8s.io/apimachinery/pkg/api/errors"
	"k8s.io/apimachinery/pkg/apis/meta/v1/unstructured"
	"k8s.io/apimachinery/pkg/runtime/schema"
	"k8s.io/client-go/rest"
	"sigs.k8s.io/controller-runtime/pkg/client"
)

const (
	poolName  = "public-ipv6"
	poolLabel = "walnuts.dev/public-ipv6"
)

func newPool() *unstructured.Unstructured {
	p := &unstructured.Unstructured{}
	p.SetGroupVersionKind(schema.GroupVersionKind{Group: "cilium.io", Version: "v2", Kind: "CiliumLoadBalancerIPPool"})
	p.SetName(poolName)
	return p
}

func installed(p *unstructured.Unstructured) (netip.Addr, error) {
	if p == nil {
		return netip.Addr{}, nil
	}
	labels, ok, err := unstructured.NestedStringMap(p.Object, "spec", "serviceSelector", "matchLabels")
	if err != nil || !ok || len(labels) != 1 || labels[poolLabel] != "true" {
		return netip.Addr{}, errors.New("refusing to modify a foreign pool selector")
	}
	expressions, _, err := unstructured.NestedSlice(p.Object, "spec", "serviceSelector", "matchExpressions")
	if err != nil || len(expressions) != 0 {
		return netip.Addr{}, errors.New("unexpected selector expressions")
	}
	blocks, ok, err := unstructured.NestedSlice(p.Object, "spec", "blocks")
	if err != nil || !ok || len(blocks) > 1 {
		return netip.Addr{}, errors.New("unexpected public IP block count")
	}
	if len(blocks) == 0 {
		return netip.Addr{}, nil
	}
	block, ok := blocks[0].(map[string]any)
	if !ok || len(block) != 1 {
		return netip.Addr{}, errors.New("invalid public IP block")
	}
	raw, _ := block["cidr"].(string)
	current, err := netip.ParsePrefix(raw)
	if err != nil || current.Bits() != 128 {
		return netip.Addr{}, errors.New("invalid public IP range")
	}
	return current.Addr(), nil
}

func reconcile(ctx context.Context, c client.Client, addrs []address) (changed, active bool, err error) {
	p := newPool()
	if err := c.Get(ctx, client.ObjectKey{Name: poolName}, p); err != nil {
		if !apierrors.IsNotFound(err) {
			return false, false, err
		}
		p = nil
	}
	current, err := installed(p)
	if err != nil {
		return false, false, err
	}
	disabled := false
	if p != nil {
		disabled, _, err = unstructured.NestedBool(p.Object, "spec", "disabled")
		if err != nil {
			return false, false, err
		}
		if !disabled && !current.IsValid() {
			return false, false, errors.New("active public pool has no block")
		}
	}
	previous := current
	if disabled {
		previous = netip.Addr{}
	}
	next := selectGateway(addrs, previous)
	// Older controllers left a stale block on disabled pools. Drain it too.
	if next == previous && next == current {
		return false, next.IsValid(), nil
	}
	create := p == nil
	if create {
		p = newPool()
		if err := unstructured.SetNestedStringMap(p.Object, map[string]string{poolLabel: "true"}, "spec", "serviceSelector", "matchLabels"); err != nil {
			return false, false, err
		}
	}
	old := p.DeepCopy()
	// Disabling alone preserves existing LB IPs. Remove the /128 in the same
	// patch so Cilium also withdraws the Service allocation on loss of PD.
	blocks := []any{}
	if next.IsValid() {
		blocks = append(blocks, map[string]any{"cidr": netip.PrefixFrom(next, 128).String()})
	}
	if err := unstructured.SetNestedSlice(p.Object, blocks, "spec", "blocks"); err != nil {
		return false, false, err
	}
	if err := unstructured.SetNestedField(p.Object, !next.IsValid(), "spec", "disabled"); err != nil {
		return false, false, err
	}
	if create {
		err = c.Create(ctx, p)
	} else {
		err = c.Patch(ctx, p, client.MergeFromWithOptions(old, client.MergeFromWithOptimisticLock{}))
	}
	if err != nil {
		return false, false, err
	}
	return true, next.IsValid(), nil
}

func controller(ctx context.Context) error {
	cfg, err := rest.InClusterConfig()
	if err != nil {
		return err
	}
	cfg.Timeout = 8 * time.Second
	c, err := client.New(cfg, client.Options{})
	if err != nil {
		return err
	}
	reg := prometheus.NewRegistry()
	last := prometheus.NewGauge(prometheus.GaugeOpts{Name: "ipv6_pd_sync_last_success_timestamp_seconds", Help: "Last completed pool reconciliation."})
	active := prometheus.NewGauge(prometheus.GaugeOpts{Name: "ipv6_pd_sync_prefix_active", Help: "Whether a usable preferred prefix is selected."})
	changes := prometheus.NewCounter(prometheus.CounterOpts{Name: "ipv6_pd_sync_changes_total", Help: "Applied pool changes."})
	runs := prometheus.NewCounterVec(prometheus.CounterOpts{Name: "ipv6_pd_sync_runs_total", Help: "Reconciliations by outcome."}, []string{"result"})
	reg.MustRegister(last, active, changes, runs)
	mux := http.NewServeMux()
	mux.Handle("/metrics", promhttp.HandlerFor(reg, promhttp.HandlerOpts{}))
	srv := &http.Server{Addr: ":9090", Handler: mux, ReadHeaderTimeout: 5 * time.Second, WriteTimeout: 10 * time.Second}
	stopped := make(chan error, 1)
	go func() { stopped <- srv.ListenAndServe() }()
	defer srv.Close()
	interval := time.Minute
	for {
		cycle, cancel := context.WithTimeout(ctx, 20*time.Second)
		rows, err := readAddresses(cycle)
		if err == nil {
			var changed, valid bool
			changed, valid, err = reconcile(cycle, c, rows)
			if err == nil {
				if changed {
					changes.Inc()
				}
				if valid {
					active.Set(1)
				} else {
					active.Set(0)
				}
				last.SetToCurrentTime()
				runs.WithLabelValues("success").Inc()
			}
		}
		cancel()
		if err != nil {
			runs.WithLabelValues("error").Inc()
			slog.Warn("keeping existing allocation after failed reconciliation", "error", err)
		} else {
			interval = time.Minute
		}
		select {
		case <-ctx.Done():
			return nil
		case err := <-stopped:
			return err
		case <-time.After(interval):
		}
		if err != nil {
			interval = min(interval*2, 5*time.Minute)
		}
	}
}
