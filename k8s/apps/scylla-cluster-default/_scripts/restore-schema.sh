# shellcheck shell=bash
set -euo pipefail
umask 077

cqlsh /var/lib/scylla/cql.m -f /config/schema.cql
