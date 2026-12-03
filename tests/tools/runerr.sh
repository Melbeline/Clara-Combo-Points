#!/bin/bash
# runs every test; prints each one whose output holds an error line (ERR, ERROR, a Lua error, a traceback), even when
# it counts no failure: an error swallowed by the mock's error handler is a problem too
cd "$(dirname "$0")"
for t in test.lua $(ls test[0-9]*.lua | sort -V); do
  r=$(../venv/bin/python -I run.py $PWD ${1:-/home/user/Clara-Combo-Points/ClaraComboPoints} $t 2>&1)
  e=$(echo "$r" | grep -E '^ERR|^ERROR|LuaError|stack traceback|attempt to (index|call|compare|perform|concatenate)' | head -3 | cut -c1-200)
  if [ -n "$e" ]; then echo "$t:"; echo "$e" | sed 's/^/    /'; fi
done
echo finished
