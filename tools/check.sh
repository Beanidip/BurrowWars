#!/usr/bin/env bash
# Burrow Wars verification gate.
#
#   tools/check.sh [/path/to/godot]          the whole gate (shader lint, import, boot, smoke,
#                                            bot soak, the unit suite, the controller run,
#                                            multiplayer): minutes
#   tools/check.sh --fast [/path/to/godot]   the inner loop: shader lint, the FAST unit subset
#                                            (tests/test_runner.gd FAST), the smoke test and a
#                                            short bot soak, headless
#   tools/check.sh --help
#
# The Godot binary is the first non-flag argument, else $BW_GODOT, else "godot".
# Fails on any script/parse error, missing resource, or failed assertion; an
# unknown flag prints this usage and exits 2. Exit 0 = everything passed.
#
# Each step has its own time limit. The boot steps are quick everywhere; the
# gameplay suite simulates whole matches and runs for minutes (around 25 on a
# machine without a GPU), so it gets a long limit of its own. Override with
#   BW_SUITE_TIMEOUT=seconds   (gameplay suite, default 3600; the fast subset 420)
#   BW_STEP_TIMEOUT=seconds    (every other step, default 300)
# A step that runs out of time says so, and for the suite names the case it
# was in (the runner prints "RUN <case>" before each one).
set -u
usage() { sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; }
MODE=full
GODOT=""
for arg in "$@"; do
  case "$arg" in
    --fast) MODE=fast ;;
    -h|--help) usage; exit 0 ;;
    --*|-?) echo "check.sh: unknown flag '$arg'" >&2; usage >&2; exit 2 ;;
    *) if [ -n "$GODOT" ]; then echo "check.sh: one Godot path only ('$GODOT' and '$arg')" >&2; usage >&2; exit 2; fi; GODOT="$arg" ;;
  esac
done
GODOT="${GODOT:-${BW_GODOT:-godot}}"
cd "$(dirname "$0")/.."
STEP_LIMIT="${BW_STEP_TIMEOUT:-300}"
SUITE_LIMIT="${BW_SUITE_TIMEOUT:-3600}"
FAST_LIMIT="${BW_SUITE_TIMEOUT:-300}"
T_START=$SECONDS
fail=0
run() {
  local limit="$1"; shift
  local name="$1"; shift
  local log; log="$(mktemp)"
  local t0=$SECONDS
  timeout "$limit" "$@" >"$log" 2>&1
  local code=$?
  # (Steam's own "[S_API] ... Failed to load module" when no Steam client runs, and the game's
  # "steam: off: ..." line quoting it, are expected wherever the GodotSteam add-on is present.)
  if grep -vE "at exit|leaked|^\[S_API\]|steam: off:" "$log" | grep -E "SCRIPT ERROR|Parse Error|Failed to load|ERROR:" >/dev/null; then code=1; fi
  if [ $code -eq 124 ]; then
    echo "FAIL  $name  (timed out after ${limit} s)"
    local last; last="$(grep -E '^RUN ' "$log" | tail -1 | sed -E 's/^RUN +//')"
    if [ -n "$last" ]; then echo "      it was in: $last"; fi
    grep -E "SCRIPT ERROR|Parse Error|ASSERT" "$log" | head -20
    fail=1
  elif [ $code -ne 0 ]; then
    echo "FAIL  $name  ($((SECONDS - t0)) s)"; grep -E "SCRIPT ERROR|Parse Error|Failed|ERROR|ASSERT|REGISTRY|at:" "$log" | head -40; fail=1
  else
    echo "PASS  $name  ($((SECONDS - t0)) s)"; grep -E "^(PASS|FAIL|skip|slow|leak|----|SUITE|shader lint)|bots:" "$log"
  fi
  rm -f "$log"
}
summary() {
  local verdict="PASS"; [ "$fail" -ne 0 ] && verdict="FAIL"
  echo "==== $1 gate: $verdict  ($((SECONDS - T_START)) s) ===="
}
# The shader and scene linter (no Godot, under a second): Godot 3 screen / depth
# built-ins, `discard` in an opaque spatial shader, colour uniforms with no
# `: source_color`. Known old problems are in tools/shader_lint_baseline.txt.
if command -v python3 >/dev/null 2>&1; then
  run 60 "shader lint" python3 tools/lint_shaders.py
  run 60 "one page is up to date" python3 tools/one_page.py --check
  run 60 "Menagerie page is up to date" python3 tools/one_page_menagerie.py --check
else
  echo "skip  shader lint  (python3 not found)"
fi
if [ "$MODE" = fast ]; then
  # The FAST subset of the unit suite, then the smoke test: no display, no
  # xvfb, no multiplayer. The runner refuses a FAST name that is not a test and exits 1
  # when nothing ran, so a renamed or removed case fails here, loudly.
  BW_TEST=@fast run "$FAST_LIMIT" "unit suite, FAST subset" "$GODOT" --headless --path . res://tests/test_runner.tscn
  # ...and the smoke test (about 75 s): the real menu -> match -> results flow.
  # It caught a results screen that stopped on an unnamed tally, which no unit
  # test did, three days after the fast gate had been passing over it.
  run "$STEP_LIMIT" "smoke: menu -> match -> pause -> results" "$GODOT" --headless --path . res://tests/smoke_runner.tscn
  # ...and the bot soak on two maps: no bot may end up stuck for good or off the map.
  BW_SOAK_SECS=50 BW_SOAK_MAPS=seed:4242,arena:starter_island run "$STEP_LIMIT" "bot soak (2 maps)" "$GODOT" --headless --path . res://tests/bot_soak.tscn
  summary FAST
  exit $fail
fi
run "$STEP_LIMIT" "import + editor validation" "$GODOT" --headless --path . --editor --quit
run 120 "boot main scene (120 frames)" "$GODOT" --headless --path . --quit-after 120
run "$STEP_LIMIT" "smoke: menu -> match -> pause -> results" "$GODOT" --headless --path . res://tests/smoke_runner.tscn
run "$STEP_LIMIT" "bot soak (3 maps)" "$GODOT" --headless --path . res://tests/bot_soak.tscn
run "$SUITE_LIMIT" "gameplay regression suite" "$GODOT" --headless --path . res://tests/test_runner.tscn
BW_LEAK=race,menagerie run "$STEP_LIMIT" "leaks: five matches back to back" "$GODOT" --headless --path . res://tests/leak_runner.tscn
run "$STEP_LIMIT" "controller only, at 1280x800" "$GODOT" --headless --path . res://tests/pad_runner.tscn
tools/net_check.sh "$GODOT" || fail=1
summary FULL
exit $fail
