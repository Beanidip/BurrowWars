#!/usr/bin/env bash
# Burrow Wars verification gate. Usage: tools/check.sh /path/to/godot
# Fails on any script/parse error, missing resource, or failed assertion.
#
# Each step has its own time limit. The boot steps are quick everywhere; the
# gameplay suite simulates whole matches and runs for minutes (around 25 on a
# machine without a GPU), so it gets a long limit of its own. Override with
#   BW_SUITE_TIMEOUT=seconds   (gameplay suite, default 3600)
#   BW_STEP_TIMEOUT=seconds    (every other step, default 300)
# A step that runs out of time says so, and for the suite names the case it
# was in (the runner prints "RUN <case>" before each one).
set -u
GODOT="${1:-godot}"
cd "$(dirname "$0")/.."
STEP_LIMIT="${BW_STEP_TIMEOUT:-300}"
SUITE_LIMIT="${BW_SUITE_TIMEOUT:-3600}"
fail=0
run() {
  local limit="$1"; shift
  local name="$1"; shift
  local log; log="$(mktemp)"
  local t0=$SECONDS
  timeout "$limit" "$@" >"$log" 2>&1
  local code=$?
  if grep -vE "at exit|leaked" "$log" | grep -E "SCRIPT ERROR|Parse Error|Failed to load|ERROR:" >/dev/null; then code=1; fi
  if [ $code -eq 124 ]; then
    echo "FAIL  $name  (timed out after ${limit} s)"
    local last; last="$(grep -E '^RUN ' "$log" | tail -1 | sed -E 's/^RUN +//')"
    if [ -n "$last" ]; then echo "      it was in: $last"; fi
    grep -E "SCRIPT ERROR|Parse Error|ASSERT" "$log" | head -20
    fail=1
  elif [ $code -ne 0 ]; then
    echo "FAIL  $name  ($((SECONDS - t0)) s)"; grep -E "SCRIPT ERROR|Parse Error|Failed|ERROR|ASSERT|REGISTRY|at:" "$log" | head -40; fail=1
  else
    echo "PASS  $name  ($((SECONDS - t0)) s)"; grep -E "^(PASS|FAIL|skip|----)|bots:" "$log"
  fi
  rm -f "$log"
}
run "$STEP_LIMIT" "import + editor validation" "$GODOT" --headless --path . --editor --quit
run 120 "boot main scene (120 frames)" "$GODOT" --headless --path . --quit-after 120
run "$STEP_LIMIT" "smoke: menu -> match -> pause -> results" "$GODOT" --headless --path . res://tests/smoke_runner.tscn
run "$SUITE_LIMIT" "gameplay regression suite" "$GODOT" --headless --path . res://tests/test_runner.tscn
run "$STEP_LIMIT" "controller only, at 1280x800" "$GODOT" --headless --path . res://tests/pad_runner.tscn
tools/net_check.sh "$GODOT" || fail=1
exit $fail
