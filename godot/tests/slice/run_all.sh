#!/usr/bin/env bash
# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: Can a player learn drag -> snap -> load window -> break ->
# restore -> win -> stars in three small levels with only touch intent?
# Date: 2026-12-21
# Repeatable verification for the thin first-playable slice.
# Uses a temporary HOME/XDG tree so tests never touch a player's save data.
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
GODOT_BIN="${GODOT_BIN:-/Volumes/KingstonXS1000Media/app/Godot.app/Contents/MacOS/Godot}"

if [[ ! -x "$GODOT_BIN" ]]; then
  echo "Godot binary not found or not executable: $GODOT_BIN" >&2
  echo "Set GODOT_BIN to override." >&2
  exit 2
fi

TMP="$(mktemp -d "${TMPDIR:-/tmp}/monkeymoon-slice.tests.XXXXXX")" || exit 2
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/home" "$TMP/data" "$TMP/config" "$TMP/cache"
export HOME="$TMP/home"
export XDG_DATA_HOME="$TMP/data"
export XDG_CONFIG_HOME="$TMP/config"
export XDG_CACHE_HOME="$TMP/cache"

status=0

if "$GODOT_BIN" --headless --path "$ROOT/godot" --import >"$TMP/import.log" 2>&1; then
  echo "PASS  import  (headless project import)"
else
  echo "FAIL  import"
  tail -n 40 "$TMP/import.log"
  exit 1
fi

run_script() {
  local name="$1"
  local script_path="$2"
  local log="$TMP/$name.log"
  local code=0
  "$GODOT_BIN" --headless --path "$ROOT/godot" --script "$script_path" >"$log" 2>&1 || code=$?
  local result
  result="$(grep -E '^RESULT passed=[0-9]+ failed=[0-9]+$' "$log" | tail -n 1 || true)"
  if [[ $code -eq 0 && "$result" == RESULT*" failed=0" ]]; then
    echo "PASS  $name  $result"
  else
    echo "FAIL  $name  (exit=$code)  $result"
    grep -E '^(FAIL|SCRIPT ERROR|ERROR:)' "$log" | head -n 40 || true
    tail -n 40 "$log"
    status=1
  fi
}

run_script core_resolution "res://tests/slice/test_first_playable.gd"
run_script ui_scene         "res://tests/slice/test_slice_ui.gd"
run_script touch_routing    "res://tests/slice/test_input_events.gd"
run_script chain_reattach   "res://tests/slice/test_reattach.gd"

smoke_log="$TMP/main_scene_smoke.log"
smoke_code=0
"$GODOT_BIN" --headless --path "$ROOT/godot" --quit-after 5 >"$smoke_log" 2>&1 || smoke_code=$?
if [[ $smoke_code -eq 0 ]] && ! grep -Eq '(^|[[:space:]])(SCRIPT )?ERROR:' "$smoke_log"; then
  echo "PASS  main_scene  (project main_scene boots 5 headless frames)"
else
  echo "FAIL  main_scene  (exit=$smoke_code)"
  tail -n 40 "$smoke_log"
  status=1
fi

if [[ $status -eq 0 ]]; then
  echo "Slice verification complete: all checks passed."
else
  echo "Slice verification found failures." >&2
fi
exit "$status"
