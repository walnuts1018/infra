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

SPOKES = [
    {
        "name": "kurumi",
        "dir": "/etc/kurumi",
        "api_url": os.environ.get("KURUMI_API_URL", "https://192.168.0.26:6443").rstrip("/"),
        "sync_ui_ca": True,
    },
    {
        "name": "biscuit",
        "dir": "/etc/biscuit",
        "api_url": os.environ.get("BISCUIT_API_URL", "https://192.168.120.15:6443").rstrip("/"),
        "sync_ui_ca": False,
    },
]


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


def sync_secret(hub_token, hub_ctx, spoke_url, spoke_token, spoke_ctx, src_name, dst_name, keys):
    src = k8s_req(HUB_URL, hub_token, hub_ctx, "GET", f"/api/v1/namespaces/{NAMESPACE}/secrets/{src_name}")
    src_data = {k: src["data"][k] for k in keys}
    dst = k8s_req(spoke_url, spoke_token, spoke_ctx, "GET", f"/api/v1/namespaces/{NAMESPACE}/secrets/{dst_name}")
    dst_data = dst.get("data", {})
    if all(dst_data.get(k) == src_data[k] for k in keys):
        print(f"unchanged secret {dst_name}")
        return False
    patch = {"data": src_data}
    k8s_req(
        spoke_url,
        spoke_token,
        spoke_ctx,
        "PATCH",
        f"/api/v1/namespaces/{NAMESPACE}/secrets/{dst_name}",
        body=patch,
        content_type="application/merge-patch+json",
    )
    print(f"updated secret {dst_name}")
    return True


def sync_berry_ui_ca(hub_token, hub_ctx, spoke_url, spoke_token, spoke_ctx):
    src = k8s_req(HUB_URL, hub_token, hub_ctx, "GET", f"/api/v1/namespaces/{NAMESPACE}/secrets/berry-ui-issuer")
    pem = base64.b64decode(src["data"]["tls.crt"]).decode("utf-8")
    dst = k8s_req(spoke_url, spoke_token, spoke_ctx, "GET", f"/api/v1/namespaces/{NAMESPACE}/configmaps/berry-argocd-ca")
    if dst.get("data", {}).get("ca.crt") == pem:
        print("unchanged configmap berry-argocd-ca")
        return False
    k8s_req(
        spoke_url,
        spoke_token,
        spoke_ctx,
        "PATCH",
        f"/api/v1/namespaces/{NAMESPACE}/configmaps/berry-argocd-ca",
        body={"data": {"ca.crt": pem}},
        content_type="application/merge-patch+json",
    )
    print("updated configmap berry-argocd-ca")
    return True


def sync_cluster_registration(hub_token, hub_ctx, spoke_name):
    tls_name = f"{spoke_name}-resource-tls"
    cluster_name = f"cluster-{spoke_name}"
    tls = k8s_req(HUB_URL, hub_token, hub_ctx, "GET", f"/api/v1/namespaces/{NAMESPACE}/secrets/{tls_name}")
    ca_sec = k8s_req(HUB_URL, hub_token, hub_ctx, "GET", f"/api/v1/namespaces/{NAMESPACE}/secrets/argocd-agent-ca")
    expected_ca = ca_sec["data"]["ca.crt"]
    resource_ca_sec = k8s_req(HUB_URL, hub_token, hub_ctx, "GET", f"/api/v1/namespaces/{NAMESPACE}/secrets/argocd-agent-resource-ca")
    expected_resource_ca = resource_ca_sec["data"]["ca.crt"]
    if tls["data"]["ca.crt"] != expected_resource_ca:
        raise RuntimeError(f"{tls_name} ca.crt does not match argocd-agent-resource-ca")

    cluster = k8s_req(HUB_URL, hub_token, hub_ctx, "GET", f"/api/v1/namespaces/{NAMESPACE}/secrets/{cluster_name}")
    cfg = json.loads(base64.b64decode(cluster["data"]["config"]).decode("utf-8"))
    tc = cfg.get("tlsClientConfig", {})
    if tc.get("caData") not in (expected_ca, expected_resource_ca):
        raise RuntimeError(f"{cluster_name} caData does not match argocd-agent-ca or argocd-agent-resource-ca")
    if (
        tc.get("caData") == expected_resource_ca
        and tc.get("certData") == tls["data"]["tls.crt"]
        and tc.get("keyData") == tls["data"]["tls.key"]
    ):
        print(f"unchanged secret {cluster_name}")
        return False
    tc["caData"] = expected_resource_ca
    tc["certData"] = tls["data"]["tls.crt"]
    tc["keyData"] = tls["data"]["tls.key"]
    cfg["tlsClientConfig"] = tc
    encoded = base64.b64encode(json.dumps(cfg).encode("utf-8")).decode("utf-8")
    k8s_req(
        HUB_URL,
        hub_token,
        hub_ctx,
        "PATCH",
        f"/api/v1/namespaces/{NAMESPACE}/secrets/{cluster_name}",
        body={"data": {"config": encoded}},
        content_type="application/merge-patch+json",
    )
    print(f"updated secret {cluster_name}")
    return True


def restart_deployment(spoke_url, spoke_token, spoke_ctx, name):
    dep = get_or_none(spoke_url, spoke_token, spoke_ctx, f"/apis/apps/v1/namespaces/{NAMESPACE}/deployments/{name}")
    if dep is None:
        print(f"skip restart deployment {name}: not found")
        return
    now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    patch = {"spec": {"template": {"metadata": {"annotations": {"kubectl.kubernetes.io/restartedAt": now}}}}}
    k8s_req(
        spoke_url,
        spoke_token,
        spoke_ctx,
        "PATCH",
        f"/apis/apps/v1/namespaces/{NAMESPACE}/deployments/{name}",
        body=patch,
        content_type="application/merge-patch+json",
    )
    print(f"restarted deployment {name}")


def sync_spoke(hub_token, hub_ctx, spoke):
    name = spoke["name"]
    token_path = os.path.join(spoke["dir"], "token")
    ca_path = os.path.join(spoke["dir"], "ca.crt")
    if not (os.path.exists(token_path) and os.path.exists(ca_path)):
        print(f"skip spoke {name}: credentials not mounted")
        return

    with open(token_path, "r", encoding="utf-8") as f:
        spoke_token = f.read().strip()
    spoke_ctx = make_ctx(ca_path)
    spoke_url = spoke["api_url"]

    ca_changed = sync_secret(hub_token, hub_ctx, spoke_url, spoke_token, spoke_ctx, "argocd-agent-ca", "argocd-agent-ca", ["ca.crt"])
    client_changed = sync_secret(
        hub_token, hub_ctx, spoke_url, spoke_token, spoke_ctx, f"{name}-client-tls", "argocd-agent-client-tls", ["tls.crt", "tls.key", "ca.crt"]
    )
    redis_changed = sync_secret(
        hub_token, hub_ctx, spoke_url, spoke_token, spoke_ctx, f"{name}-redis-tls", "argocd-redis-tls", ["tls.crt", "tls.key", "ca.crt"]
    )
    if spoke["sync_ui_ca"]:
        sync_berry_ui_ca(hub_token, hub_ctx, spoke_url, spoke_token, spoke_ctx)
    sync_cluster_registration(hub_token, hub_ctx, name)

    # argocd-redis、argocd-agent-agentの順で再起動する。
    if redis_changed:
        restart_deployment(spoke_url, spoke_token, spoke_ctx, "argocd-redis")
    if ca_changed or client_changed:
        restart_deployment(spoke_url, spoke_token, spoke_ctx, "argocd-agent-agent")
    print(f"certificate sync complete for {name}")


def main():
    with open(f"{HUB_SA_DIR}/token", "r", encoding="utf-8") as f:
        hub_token = f.read().strip()
    hub_ctx = make_ctx(f"{HUB_SA_DIR}/ca.crt")

    for spoke in SPOKES:
        sync_spoke(hub_token, hub_ctx, spoke)


if __name__ == "__main__":
    main()
