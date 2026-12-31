#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
check() {
  local log="build/$1.log"
  shift
  timeout 180 godot --headless --path game "$@" 2>&1 | tee "$log"
  if grep -E '(SCRIPT ERROR|^ERROR:|^FAIL )' "$log"; then exit 1; fi
}
check textures --import
check bake --script ../scripts/bake.gd
python3 .agents/skills/godot-nodes-scenes/scripts/check_godot_project.py game --strict
check import --import
check core --script ../tests/core.gd
check vehicle --script ../tests/vehicle.gd
check rendering --script ../tests/rendering.gd
check landscape --script ../tests/landscape.gd
check rails --script ../tests/rails.gd
check extended --script ../tests/extended.gd
check interface --script ../tests/interface.gd
check gps --script ../tests/gps.gd
check glass --script ../tests/glass.gd
check shutdown --script ../tests/shutdown.gd
check client --script ../tests/client.gd
check final --script ../tests/final.gd
check long --script ../tests/long.gd
# A script can stop before quit() and still leave a successful process exit.
grep -Eq '^core checks=[1-9][0-9]* failures=0$' build/core.log
grep -Eq '^vehicle checks=[1-9][0-9]* failures=0$' build/vehicle.log
grep -Eq '^rendering checks=[1-9][0-9]* failures=0$' build/rendering.log
grep -Eq '^landscape checks=[1-9][0-9]* failures=0$' build/landscape.log
grep -Eq '^rails checks=[1-9][0-9]* failures=0$' build/rails.log
grep -Eq '^extended checks=[1-9][0-9]* failures=0$' build/extended.log
grep -Eq '^interface checks=[1-9][0-9]* failures=0$' build/interface.log
grep -Eq '^gps checks=[1-9][0-9]* failures=0 poses=[1-9][0-9]*$' build/gps.log
grep -Eq '^glass checks=[1-9][0-9]* failures=0$' build/glass.log
grep -Fx 'menu exit with radio' build/shutdown.log
grep -Fx 'client failures=0 online=false' build/client.log
grep -Eq '^final checks=[1-9][0-9]* failures=0$' build/final.log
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
# Use a fresh process for the extra reconnect suite. Keep the production
# per-IP admission limit intact after the malformed/expiry tests.
if grep -E '(SCRIPT ERROR|^ERROR:)' build/server.log; then exit 1; fi
kill "$pid"
wait "$pid" || true
godot --headless --path game --script ../server/main.gd > build/peers-server.log 2>&1 &
pid=$!
for i in {1..50}; do
  if grep -q 'Listening' build/peers-server.log; then break; fi
  sleep 0.2
done
grep -q '^Listening 9080' build/peers-server.log
check peers --script ../tests/client.gd -- --online
grep -Fx "client failures=0 online=true" build/peers.log
if grep -E '(SCRIPT ERROR|^ERROR:)' build/peers-server.log; then exit 1; fi
