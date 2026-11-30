#!/usr/bin/env python3
"""Reconcile the Kandev executor and profile declared in config.json."""

from __future__ import annotations

import http.cookiejar
import json
import os
from pathlib import Path
import sys
import time
import urllib.error
import urllib.parse
import urllib.request


BASE_URL = os.environ.get("KANDEV_SYNC_BASE_URL", "http://127.0.0.1:38429").rstrip("/")
CONFIG_PATH = Path(os.environ.get("KANDEV_SYNC_CONFIG", "/etc/kandev-sync/config.json"))
MARKER_PATH = Path(os.environ.get("KANDEV_SYNC_MARKER", "/tmp/kandev-sync/ready"))
TIMEOUT = float(os.environ.get("KANDEV_SYNC_TIMEOUT", "10"))
INTERVAL = float(os.environ.get("KANDEV_SYNC_INTERVAL", "30"))


class ReconcileError(RuntimeError):
    pass


class KandevClient:
    def __init__(self, base_url: str, timeout: float = TIMEOUT):
        self.base_url = base_url.rstrip("/")
        self.timeout = timeout
        self.cookies = http.cookiejar.CookieJar()
        self.opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(self.cookies))

    def request(self, method: str, path: str, payload: dict | None = None):
        data = None if payload is None else json.dumps(payload).encode()
        request = urllib.request.Request(
            self.base_url + path,
            data=data,
            method=method,
            headers={"Content-Type": "application/json", "Accept": "application/json"},
        )
        try:
            with self.opener.open(request, timeout=self.timeout) as response:
                body = response.read()
        except urllib.error.HTTPError as error:
            error.read()
            raise ReconcileError(f"{method} {path} returned HTTP {error.code}") from error
        except (urllib.error.URLError, TimeoutError) as error:
            raise ReconcileError(f"{method} {path} failed: {error}") from error
        if not body:
            return {}
        try:
            return json.loads(body)
        except json.JSONDecodeError as error:
            raise ReconcileError(f"{method} {path} returned invalid JSON") from error

    def wait_ready(self, attempts: int = 60, delay: float = 2):
        for attempt in range(attempts):
            try:
                self.request("GET", "/ready")
                return
            except ReconcileError:
                if attempt + 1 == attempts:
                    raise
                time.sleep(delay)

    def authenticate(self, email: str, password: str):
        state = self.request("GET", "/api/v1/auth/me")
        mode = state.get("mode")
        if mode not in {"disabled", "setup", "enabled"}:
            raise ReconcileError(f"unexpected authentication mode: {mode!r}")
        if mode == "disabled":
            raise ReconcileError("Kandev authentication is disabled; refusing to reconcile administrator settings")
        if state.get("authenticated"):
            return
        route = "/api/v1/auth/setup" if mode == "setup" else "/api/v1/auth/login"
        self.request("POST", route, {"email": email, "password": password})
        state = self.request("GET", "/api/v1/auth/me")
        if not state.get("authenticated"):
            raise ReconcileError("authentication did not establish an authenticated session")


def _named(items, name: str, kind: str):
    matches = [item for item in items if item.get("name") == name]
    if len(matches) > 1:
        raise ReconcileError(f"multiple {kind}s have the desired name {name!r}")
    return matches[0] if matches else None


def reconcile(client: KandevClient, desired: dict):
    executor = desired.get("executor")
    profile = desired.get("profile")
    if not isinstance(executor, dict) or not executor.get("name") or not executor.get("type"):
        raise ReconcileError("config.executor must include non-empty name and type")
    if not isinstance(profile, dict) or not profile.get("name"):
        raise ReconcileError("config.profile must include a non-empty name")

    executor_fields = {"name": executor["name"], "type": executor["type"],
                       "status": executor.get("status", "active"),
                       "resumable": executor.get("resumable", True),
                       "config": executor.get("config", {})}
    executors = client.request("GET", "/api/v1/executors").get("executors", [])
    current_executor = _named(executors, executor_fields["name"], "executor")
    if current_executor is None:
        created = client.request("POST", "/api/v1/executors", {**executor_fields, "is_system": False})
        executor_id = created.get("id")
        if not executor_id:
            raise ReconcileError("executor create response did not include id")
    else:
        executor_id = current_executor.get("id")
        if not executor_id:
            raise ReconcileError("executor list entry did not include id")
        if any(current_executor.get(key) != value for key, value in executor_fields.items()):
            client.request("PATCH", "/api/v1/executors/" + urllib.parse.quote(executor_id, safe=""), executor_fields)

    profile_fields = {
        "name": profile["name"],
        "mcp_policy": profile.get("mcp_policy", ""),
        "config": profile.get("config", {}),
        "prepare_script": profile.get("prepare_script", ""),
        "cleanup_script": profile.get("cleanup_script", ""),
        "env_vars": profile.get("env_vars", []),
    }
    base = "/api/v1/executors/" + urllib.parse.quote(executor_id, safe="") + "/profiles"
    profiles = client.request("GET", base).get("profiles", [])
    current_profile = _named(profiles, profile_fields["name"], "profile")
    if current_profile is None:
        created = client.request("POST", base, profile_fields)
        if not created.get("id"):
            raise ReconcileError("profile create response did not include id")
    elif any(current_profile.get(key, [] if key == "env_vars" else "" if key in {"mcp_policy", "prepare_script", "cleanup_script"} else {}) != value
             for key, value in profile_fields.items()):
        profile_id = current_profile.get("id")
        if not profile_id:
            raise ReconcileError("profile list entry did not include id")
        client.request("PATCH", base + "/" + urllib.parse.quote(profile_id, safe=""), profile_fields)


def main() -> int:
    MARKER_PATH.unlink(missing_ok=True)
    try:
        email = os.environ["KANDEV_ADMIN_EMAIL"]
        password = os.environ["KANDEV_ADMIN_PASSWORD"]
        client = KandevClient(BASE_URL)
    except KeyError as error:
        print(f"Kandev reconciliation requires environment variable {error.args[0]}", file=sys.stderr)
        return 1

    while True:
        try:
            desired = json.loads(CONFIG_PATH.read_text())
            client.wait_ready(attempts=1)
            client.authenticate(email, password)
            reconcile(client, desired)
            MARKER_PATH.parent.mkdir(parents=True, exist_ok=True)
            temporary = MARKER_PATH.with_name(MARKER_PATH.name + ".tmp")
            temporary.write_text("ready\n")
            temporary.replace(MARKER_PATH)
        except (OSError, json.JSONDecodeError, ReconcileError) as error:
            print(f"Kandev reconciliation failed: {error}", file=sys.stderr)
            MARKER_PATH.unlink(missing_ok=True)
        except Exception as error:
            print(f"Kandev reconciliation failed unexpectedly: {type(error).__name__}", file=sys.stderr)
            MARKER_PATH.unlink(missing_ok=True)
        time.sleep(INTERVAL)


if __name__ == "__main__":
    raise SystemExit(main())
