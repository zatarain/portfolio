#!/bin/sh
# PostgreSQL startup script for Nomad
# Handles initialization and startup of PostgreSQL service

set -eu

PGDATA="${PGDATA:-/var/db/postgresql/pgdata}"

# Ensure the persistent data directory exists with correct permissions
mkdir -p "$PGDATA"
chown postgres:postgres "$(dirname "$PGDATA")"
chown postgres:postgres "$PGDATA"
chmod 700 "$PGDATA"

# Initialize database cluster if not already initialized
if [ ! -f "$PGDATA/PG_VERSION" ]; then
  echo "Initializing PostgreSQL cluster..."
  su postgres -c "/usr/local/bin/initdb -D '$PGDATA'"
fi

if [ "${1:-}" = "--only-init" ]; then
  exit 0
fi

if [ "${1:-}" = "--credentials-stdin" ]; then
  IFS= read -r POSTGRES_USERNAME || { echo "Missing PostgreSQL username on stdin" >&2; exit 1; }
  IFS= read -r POSTGRES_PASSWORD || { echo "Missing PostgreSQL password on stdin" >&2; exit 1; }
  IFS= read -r POSTGRES_DB || { echo "Missing PostgreSQL database name on stdin" >&2; exit 1; }
  export POSTGRES_USERNAME POSTGRES_PASSWORD POSTGRES_DB
fi

: "${POSTGRES_USERNAME:?POSTGRES_USERNAME must be set}"
: "${POSTGRES_PASSWORD:?POSTGRES_PASSWORD must be set}"
: "${POSTGRES_DB:?POSTGRES_DB must be set}"

SOCKET_DIR="/var/run/postgres-nomad"
mkdir -p "$SOCKET_DIR"
chown postgres:postgres "$SOCKET_DIR"
chmod 700 "$SOCKET_DIR"

echo "Starting PostgreSQL temporarily to reconcile roles and database..."
su postgres -c "/usr/local/bin/pg_ctl -D '$PGDATA' -o \"-c listen_addresses='' -c unix_socket_directories='$SOCKET_DIR'\" -w start"

stop_temporary_server() {
  su postgres -c "/usr/local/bin/pg_ctl -D '$PGDATA' -m fast -w stop"
}

trap stop_temporary_server EXIT
trap 'stop_temporary_server; exit 1' HUP INT TERM

su -m postgres -c "/usr/local/bin/psql -h '$SOCKET_DIR' -p 5432 -d postgres -v ON_ERROR_STOP=1 -f /usr/local/etc/postgres-provision.sql"
unset POSTGRES_PASSWORD
stop_temporary_server
trap - EXIT HUP INT TERM

echo "Starting PostgreSQL..."
exec su postgres -c "postgres -D '$PGDATA' -c listen_addresses=0.0.0.0"
