#!/bin/bash
# runs every test (4 at a time) on a ClaraComboPoints folder ($1); writes each one's output to $2/<test>.out and prints,
# per test not fully passing: its FAIL count, its last line, its first error lines (ERR, a Lua error, a traceback); then
# every KNOWN line (a fault of Clara's a test shows, not a failure)
cd "$(dirname "$0")"
addon=${1:-/home/user/Clara-Combo-Points/ClaraComboPoints}
out=${2:-/tmp/claude-0/-home-user/a40ebf08-b1d3-5823-a679-3c8357a6d5fa/scratchpad/suite_out}
mkdir -p "$out"
ls test.lua test[0-9]*.lua | sort -V | xargs -P 4 -I{} sh -c 'timeout 600 ../venv/bin/python -I run.py "$PWD" "$1" "$2" > "$3/$2.out" 2>&1 || [ $? != 124 ] || echo "ERR TIMEOUT: still running after 600 s (a loop that never ends?)" >> "$3/$2.out"' _ "$addon" {} "$out"
for t in test.lua $(ls test[0-9]*.lua | sort -V); do
  r="$out/$t.out"
  n=$(grep -c '  FAIL' "$r")
  last=$(grep -v '^ERR error handler' "$r" | tail -1)
  e=$(grep -E '^ERR|^ERROR|LuaError|stack traceback' "$r" | head -2 | cut -c1-220)
  if [ "$n" != "0" ] || ! echo "$last" | grep -q "^0 failure\|ALL OK" || [ -n "$e" ]; then
    echo "$t: $n fails | $(echo "$last" | cut -c1-100)"; [ -n "$e" ] && echo "$e" | sed 's/^/    /'
  fi
done
# (a fault of Clara's a test shows and keeps showing until it is fixed: its KNOWN lines, every run)
k=$(grep -l '^  KNOWN ' "$out"/*.out 2>/dev/null)
if [ -n "$k" ]; then
  echo "known faults of Clara's (KNOWN, not failures):"
  for r in $k; do grep '^  KNOWN ' "$r" | cut -c1-230 | sed "s|^  KNOWN |    $(basename "$r" .out): |"; done
fi
echo finished
