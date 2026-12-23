import base64
import datetime
import json
import os
import ssl
import urllib.error
import urllib.request

NAMESPACE = "argocd"
HUB_URL = "https://kubernetes.default.svc"
HUB_SA_DIR = "/var/run/secrets/kubernetes.io/serviceaccount"
SPOKE_DIR = "/etc/kurumi"
SPOKE_URL = os.environ.get("KURUMI_API_URL", "https://192.168.0.26:6443").rstrip("/")


def make_ctx(ca_path: str) -> ssl.SSLContext:
    return ssl.create_default_context(cafile=ca_path)


def k8s_req(base: str, token: str, ctx: ssl.SSLContext, method: str, path: str, body=None, content_type: str = "application/json"):
    headers = {"Authorization": f"Bearer {token}", "Accept": "application/json"}
    data = None
    if body is not None:
        data = json.dumps(body).encode("utf-8")
        headers["Content-Type"] = content_type
    req = urllib.request.Request(f"{base}{path}", data=data, headers=headers, method=method)
    with urllib.request.urlopen(req, context=ctx, timeout=30) as resp:
        return json.loads(resp.read().decode("utf-8"))


def get_or_none(base: str, token: str, ctx: ssl.SSLContext, path: str):
    try:
        return k8s_req(base, token, ctx, "GET", path)
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return None
        raise


def sync_secret(hub_token, hub_ctx, spoke_token, spoke_ctx, src_name, dst_name, keys):
    src = k8s_req(hub_url := HUB_URL, hub_token, hub_ctx, "GET", f"/api/v1/namespaces/{NAMESPACE}/secrets/{src_name}")
    src_data = {k: src["data"][k] for k in keys}
    dst = k8s_req(SPOKE_URL, spoke_token, spoke_ctx, "GET", f"/api/v1/namespaces/{NAMESPACE}/secrets/{dst_name}")
    dst_data = dst.get("data", {})
    if all(dst_data.get(k) == src_data[k] for k in keys):
        print(f"unchanged secret {dst_name}")
        return False
    patch = {"data": src_data}
    k8s_req(
        SPOKE_URL,
        spoke_token,
        spoke_ctx,
        "PATCH",
        f"/api/v1/namespaces/{NAMESPACE}/secrets/{dst_name}",
        body=patch,
        content_type="application/merge-patch+json",
    )
    print(f"updated secret {dst_name}")
    return True


def sync_berry_ui_ca(hub_token, hub_ctx, spoke_token, spoke_ctx):
    src = k8s_req(HUB_URL, hub_token, hub_ctx, "GET", f"/api/v1/namespaces/{NAMESPACE}/secrets/berry-ui-issuer")
    pem = base64.b64decode(src["data"]["tls.crt"]).decode("utf-8")
    dst = k8s_req(SPOKE_URL, spoke_token, spoke_ctx, "GET", f"/api/v1/namespaces/{NAMESPACE}/configmaps/berry-argocd-ca")
    if dst.get("data", {}).get("ca.crt") == pem:
        print("unchanged configmap berry-argocd-ca")
        return False
    k8s_req(
        SPOKE_URL,
        spoke_token,
        spoke_ctx,
        "PATCH",
        f"/api/v1/namespaces/{NAMESPACE}/configmaps/berry-argocd-ca",
        body={"data": {"ca.crt": pem}},
        content_type="application/merge-patch+json",
    )
    print("updated configmap berry-argocd-ca")
    return True


def sync_cluster_registration(hub_token, hub_ctx):
    tls = k8s_req(HUB_URL, hub_token, hub_ctx, "GET", f"/api/v1/namespaces/{NAMESPACE}/secrets/kurumi-resource-tls")
    ca_sec = k8s_req(HUB_URL, hub_token, hub_ctx, "GET", f"/api/v1/namespaces/{NAMESPACE}/secrets/argocd-agent-ca")
    expected_ca = ca_sec["data"]["ca.crt"]
    resource_ca_sec = k8s_req(HUB_URL, hub_token, hub_ctx, "GET", f"/api/v1/namespaces/{NAMESPACE}/secrets/argocd-agent-resource-ca")
    if tls["data"]["ca.crt"] != resource_ca_sec["data"]["ca.crt"]:
        raise RuntimeError("kurumi-resource-tls ca.crt does not match argocd-agent-resource-ca")

    cluster = k8s_req(HUB_URL, hub_token, hub_ctx, "GET", f"/api/v1/namespaces/{NAMESPACE}/secrets/cluster-kurumi")
    cfg = json.loads(base64.b64decode(cluster["data"]["config"]).decode("utf-8"))
    tc = cfg.get("tlsClientConfig", {})
    if tc.get("caData") != expected_ca:
        raise RuntimeError("cluster-kurumi caData does not match argocd-agent-ca")
    if tc.get("certData") == tls["data"]["tls.crt"] and tc.get("keyData") == tls["data"]["tls.key"]:
        print("unchanged secret cluster-kurumi")
        return False
    tc["certData"] = tls["data"]["tls.crt"]
    tc["keyData"] = tls["data"]["tls.key"]
    cfg["tlsClientConfig"] = tc
    encoded = base64.b64encode(json.dumps(cfg).encode("utf-8")).decode("utf-8")
    k8s_req(
        HUB_URL,
        hub_token,
        hub_ctx,
        "PATCH",
        f"/api/v1/namespaces/{NAMESPACE}/secrets/cluster-kurumi",
        body={"data": {"config": encoded}},
        content_type="application/merge-patch+json",
    )
    print("updated secret cluster-kurumi")
    return True


def restart_deployment(spoke_token, spoke_ctx, name):
    dep = get_or_none(SPOKE_URL, spoke_token, spoke_ctx, f"/apis/apps/v1/namespaces/{NAMESPACE}/deployments/{name}")
    if dep is None:
        print(f"skip restart deployment {name}: not found")
        return
    now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    patch = {"spec": {"template": {"metadata": {"annotations": {"kubectl.kubernetes.io/restartedAt": now}}}}}
    k8s_req(
        SPOKE_URL,
        spoke_token,
        spoke_ctx,
        "PATCH",
        f"/apis/apps/v1/namespaces/{NAMESPACE}/deployments/{name}",
        body=patch,
        content_type="application/merge-patch+json",
    )
    print(f"restarted deployment {name}")


def main():
    with open(f"{HUB_SA_DIR}/token", "r", encoding="utf-8") as f:
        hub_token = f.read().strip()
    hub_ctx = make_ctx(f"{HUB_SA_DIR}/ca.crt")

    with open(f"{SPOKE_DIR}/token", "r", encoding="utf-8") as f:
        spoke_token = f.read().strip()
    spoke_ctx = make_ctx(f"{SPOKE_DIR}/ca.crt")

    ca_changed = sync_secret(hub_token, hub_ctx, spoke_token, spoke_ctx, "argocd-agent-ca", "argocd-agent-ca", ["ca.crt"])
    client_changed = sync_secret(
        hub_token, hub_ctx, spoke_token, spoke_ctx, "kurumi-client-tls", "argocd-agent-client-tls", ["tls.crt", "tls.key", "ca.crt"]
    )
    redis_changed = sync_secret(
        hub_token, hub_ctx, spoke_token, spoke_ctx, "kurumi-redis-tls", "argocd-redis-tls", ["tls.crt", "tls.key", "ca.crt"]
    )
    sync_berry_ui_ca(hub_token, hub_ctx, spoke_token, spoke_ctx)
    sync_cluster_registration(hub_token, hub_ctx)

    if ca_changed or client_changed:
        restart_deployment(spoke_token, spoke_ctx, "argocd-agent-agent")
    if redis_changed:
        restart_deployment(spoke_token, spoke_ctx, "argocd-redis")
    print("certificate sync complete")


if __name__ == "__main__":
    main()
