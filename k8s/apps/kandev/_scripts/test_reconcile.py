import copy
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import reconcile as sync
from reconcile import KandevClient, ReconcileError, reconcile


class FakeClient:
    def __init__(self):
        self.executors = []
        self.profiles = {}
        self.calls = []
        self.next_id = 1

    def request(self, method, path, payload=None):
        self.calls.append((method, path, payload))
        if path == "/api/v1/executors" and method == "GET":
            return {"executors": self.executors}
        if path == "/api/v1/executors" and method == "POST":
            record = {**copy.deepcopy(payload), "id": f"executor-{self.next_id}"}
            self.next_id += 1
            self.executors.append(record)
            self.profiles[record["id"]] = []
            return record
        if path.startswith("/api/v1/executors/") and path.endswith("/profiles"):
            executor_id = path.split("/")[4]
            if method == "GET":
                return {"profiles": self.profiles[executor_id]}
            if method == "POST":
                record = {**copy.deepcopy(payload), "id": f"profile-{self.next_id}", "executor_id": executor_id}
                self.next_id += 1
                self.profiles[executor_id].append(record)
                return record
        if path.startswith("/api/v1/executors/") and "/profiles/" in path and method == "PATCH":
            executor_id, profile_id = path.split("/")[4], path.rsplit("/", 1)[1]
            record = next(item for item in self.profiles[executor_id] if item["id"] == profile_id)
            record.update(payload)
            return record
        if path.startswith("/api/v1/executors/") and method == "PATCH":
            executor_id = path.rsplit("/", 1)[1]
            record = next(item for item in self.executors if item["id"] == executor_id)
            record.update(payload)
            return record
        raise AssertionError((method, path, payload))


class ReconcileTests(unittest.TestCase):
    def setUp(self):
        self.desired = {
            "executor": {"name": "Cluster", "type": "k8s", "config": {"namespace": "tasks"}},
            "profile": {"name": "Codex", "mcp_policy": "{}", "config": {"image": "agent:1"}},
        }

    def test_create_then_second_run_is_idempotent_and_repairs_drift(self):
        client = FakeClient()
        reconcile(client, self.desired)
        self.assertEqual(1, len(client.executors))
        self.assertEqual(1, len(client.profiles["executor-1"]))
        call_count = len(client.calls)

        reconcile(client, self.desired)
        self.assertEqual(call_count + 2, len(client.calls))  # list executor and profiles only

        self.desired["profile"]["config"]["image"] = "agent:2"
        reconcile(client, self.desired)
        self.assertEqual({"image": "agent:2"}, client.profiles["executor-1"][0]["config"])
        self.assertEqual("PATCH", client.calls[-1][0])

    def test_initial_sync_readiness_survives_failures_and_sidecar_restart(self):
        with tempfile.TemporaryDirectory() as directory:
            marker = Path(directory) / "state" / "ready"
            config = Path(directory) / "config.json"
            config.write_text(json.dumps(self.desired))
            readiness = []

            def observe():
                readiness.append(marker.exists())
                if len(readiness) in (4, 5):
                    raise KeyboardInterrupt

            with (
                patch.dict("os.environ", {"KANDEV_ADMIN_EMAIL": "admin@example.test", "KANDEV_ADMIN_PASSWORD": "password"}),
                patch.object(sync, "CONFIG_PATH", config),
                patch.object(sync, "MARKER_PATH", marker),
                patch.object(sync, "KandevClient"),
                patch.object(sync, "reconcile", side_effect=[
                    ReconcileError("initial failure"), None, ReconcileError("temporary failure"),
                    RuntimeError("unexpected failure"), ReconcileError("restart failure"),
                ]),
                patch.object(sync.time, "sleep", side_effect=lambda _: observe()),
            ):
                for _ in range(2):
                    with self.assertRaises(KeyboardInterrupt):
                        sync.main()

            self.assertEqual([False, True, True, True, True], readiness)

    def test_duplicate_names_fail_without_mutating_resources(self):
        client = FakeClient()
        client.executors = [
            {"id": "one", "name": "Cluster"},
            {"id": "two", "name": "Cluster"},
        ]
        with self.assertRaisesRegex(ReconcileError, "multiple executors"):
            reconcile(client, self.desired)
        self.assertEqual(["GET"], [call[0] for call in client.calls])

    def test_authentication_only_bootstraps_setup_mode(self):
        class AuthClient(KandevClient):
            def __init__(self, mode):
                self.mode = mode
                self.authenticated = False
                self.calls = []

            def request(self, method, path, payload=None):
                self.calls.append((method, path, payload))
                if path == "/api/v1/auth/me":
                    return {"mode": self.mode, "authenticated": self.authenticated}
                if path == "/api/v1/auth/setup":
                    self.mode = "enabled"
                    self.authenticated = True
                if path == "/api/v1/auth/login":
                    self.authenticated = True
                return {}

        setup = AuthClient("setup")
        setup.authenticate("admin@example.test", "password")
        self.assertEqual("/api/v1/auth/setup", setup.calls[1][1])

        login = AuthClient("enabled")
        login.authenticate("admin@example.test", "password")
        self.assertEqual("/api/v1/auth/login", login.calls[1][1])
        self.assertNotIn("/api/v1/auth/setup", [call[1] for call in login.calls])

        disabled = AuthClient("disabled")
        with self.assertRaisesRegex(ReconcileError, "authentication is disabled"):
            disabled.authenticate("admin@example.test", "password")
        self.assertEqual(["/api/v1/auth/me"], [call[1] for call in disabled.calls])


if __name__ == "__main__":
    unittest.main()
