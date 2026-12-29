#!/usr/bin/env bash
# Starts `relate serve` in the background and waits until it answers.
# Writes the PID to relate.pid so the teardown step can stop it.
set -euo pipefail

DB="${DB:-./db}"
HTTP_PORT="${HTTP_PORT:-7474}"
BOLT_PORT="${BOLT_PORT:-7687}"
AUTH="${AUTH:-neo4j:testpassword}"
LOG="${LOG:-relate-serve.log}"

relate serve \
  --database "$DB" \
  --host 127.0.0.1 \
  --http "$HTTP_PORT" \
  --bolt "$BOLT_PORT" \
  --auth "$AUTH" > "$LOG" 2>&1 &

echo $! > relate.pid

# Poll the discovery document. A port clash or a crash shows up as a dead
# process, so check that too rather than waiting out the whole timeout.
for _ in $(seq 1 100); do
  if ! kill -0 "$(cat relate.pid)" 2>/dev/null; then
    echo "relate serve exited during startup:"; cat "$LOG"; exit 1
  fi
  if curl -fsS "http://127.0.0.1:${HTTP_PORT}/" > /dev/null 2>&1; then
    echo "relate serve is ready on 127.0.0.1:${HTTP_PORT} (http) / ${BOLT_PORT} (bolt)"
    exit 0
  fi
  sleep 0.1
done

echo "relate serve did not answer within 10s:"; cat "$LOG"; exit 1
