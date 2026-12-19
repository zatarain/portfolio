#!/bin/sh
# Nomad raw_exec wrapper for the harry-potter reverse-proxy jail.
#
# hp run in attached mode keeps this task in the foreground. The EXIT/INT/TERM
# trap stops and removes the jail so Nomad can replace or stop it cleanly.
set -u

HP_BIN="${HP_BIN:-/usr/local/bin/hp}"
NAME="${HP_JAIL_NAME:-reverse-proxy}"
IMAGE="${HP_IMAGE:-reverse-proxy:latest}"
HTTP_PORT="${HP_HTTP_PORT:-80}"
HTTPS_PORT="${HP_HTTPS_PORT:-443}"

child=""

cleanup() {
  trap - EXIT INT TERM
  if [ -n "$child" ]; then
    kill -TERM "$child" 2>/dev/null || true
    wait "$child" 2>/dev/null || true
    child=""
  fi

  "$HP_BIN" stop "$NAME" >/dev/null 2>&1 || true

  attempt=1
  while [ "$attempt" -le 10 ]; do
    if output=$("$HP_BIN" rm "$NAME" 2>&1); then
      break
    fi
    case "$output" in
      *busy*) sleep 1 ;;
      *) break ;;
    esac
    attempt=$((attempt + 1))
  done
}

trap cleanup EXIT INT TERM

# Remove a jail left behind by an unclean shutdown before reusing the name.
cleanup
trap cleanup EXIT INT TERM

"$HP_BIN" run --name "$NAME" \
  -p "$HTTP_PORT:80" -p "$HTTPS_PORT:443" \
  "$IMAGE" &
child=$!

status=0
wait "$child" || status=$?
child=""
cleanup
exit "$status"
