set -euo pipefail
umask 077

python3 - <<'PY'
import os
import subprocess
import sys

password = os.environ["SCYLLA_ADMIN_PASSWORD"]
if "\n" in password or "\r" in password:
    raise SystemExit("ScyllaDB admin password contains a line break")

escaped_password = password.replace("'", "''")
queries = f"""CREATE ROLE IF NOT EXISTS 'cassandra'
WITH PASSWORD = '{escaped_password}' AND SUPERUSER = true AND LOGIN = true;
ALTER ROLE 'cassandra'
WITH PASSWORD = '{escaped_password}' AND SUPERUSER = true AND LOGIN = true;
"""

result = subprocess.run(
    ["cqlsh", "/var/lib/scylla/cql.m"],
    input=queries,
    text=True,
    capture_output=True,
    check=False,
)
if result.returncode != 0:
    safe_stderr = result.stderr.replace(password, "<redacted>").replace(escaped_password, "<redacted>")
    print(safe_stderr, file=sys.stderr)
    raise SystemExit(result.returncode)

print("ScyllaDB admin role is ready")
PY
