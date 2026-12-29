#!/usr/bin/env bash
# Stops the server started by start-relate.sh. Safe to run when it is not up.
set -euo pipefail

if [ ! -f relate.pid ]; then
  echo "No relate.pid - nothing to stop"
  exit 0
fi

PID="$(cat relate.pid)"
if kill -0 "$PID" 2>/dev/null; then
  kill "$PID"
  for _ in $(seq 1 20); do
    kill -0 "$PID" 2>/dev/null || break
    sleep 0.1
  done
  kill -0 "$PID" 2>/dev/null && kill -9 "$PID" || true
  echo "Stopped relate serve (pid $PID)"
else
  echo "relate serve (pid $PID) was not running"
fi
rm -f relate.pid
