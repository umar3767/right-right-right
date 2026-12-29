#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
check() {
  local log="build/$1.log"
  shift
  timeout 180 godot --headless --path game "$@" 2>&1 | tee "$log"
  if grep -E '(SCRIPT ERROR|^ERROR:|^FAIL )' "$log"; then exit 1; fi
}
check bake --script ../scripts/bake.gd
check import --import
check core --script ../tests/core.gd
check vehicle --script ../tests/vehicle.gd
check extended --script ../tests/extended.gd
check client --script ../tests/client.gd
check long --script ../tests/long.gd
# A script can stop before quit() and still leave a successful process exit.
grep -Eq '^core checks=[1-9][0-9]* failures=0$' build/core.log
grep -Eq '^vehicle checks=[1-9][0-9]* failures=0 checks=[1-9][0-9]* failures=0$' build/extended.log
grep -Fx 'client failures=0 online=false' build/client.log
grep -Eq '^long trip metres=[0-9]+ ticks=72000 peak_chunks=[1-7] ' build/long.log
godot --headless --path game --script ../server/main.gd > build/server.log 2>&1 &
pid=$!
trap 'kill "$pid" || true' EXIT
for i in {1..50}; do
  if grep -q 'Listening' build/server.log; then break; fi
  sleep 0.2
done
grep -q '^Listening 9080' build/server.log
ROAD_URL=ws://127.0.0.1:9080 node tests/online.mjs
for delay in 50 150 300; do
  ROAD_JITTER=1 ROAD_DELAY=$delay ROAD_URL=ws://127.0.0.1:9080 node tests/online.mjs
done
node tests/frames.mjs
node tests/expiry.mjs
if grep -E '(SCRIPT ERROR|^ERROR:)' build/server.log; then exit 1; fi
 build/vehicle.log
grep -Eq '^extended checks=[1-9][0-9]* failures=0$' build/extended.log
grep -Fx 'client failures=0 online=false' build/client.log
grep -Eq '^long trip metres=[0-9]+ ticks=72000 peak_chunks=[1-7] ' build/long.log
godot --headless --path game --script ../server/main.gd > build/server.log 2>&1 &
pid=$!
trap 'kill "$pid" || true' EXIT
for i in {1..50}; do
  if grep -q 'Listening' build/server.log; then break; fi
  sleep 0.2
done
grep -q '^Listening 9080' build/server.log
ROAD_URL=ws://127.0.0.1:9080 node tests/online.mjs
for delay in 50 150 300; do
  ROAD_JITTER=1 ROAD_DELAY=$delay ROAD_URL=ws://127.0.0.1:9080 node tests/online.mjs
done
node tests/frames.mjs
node tests/expiry.mjs
if grep -E '(SCRIPT ERROR|^ERROR:)' build/server.log; then exit 1; fi
