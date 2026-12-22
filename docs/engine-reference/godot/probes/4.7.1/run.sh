#!/usr/bin/env bash
# Godot 4.7.1 API proof probes — repeatable runner.
# Usage (from the repository root OR anywhere): bash docs/engine-reference/godot/probes/4.7.1/run.sh
# The binary may be overridden with GODOT=/path/to/Godot. HOME/XDG are isolated to /tmp.
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GODOT="${GODOT:-/Volumes/KingstonXS1000Media/app/Godot.app/Contents/MacOS/Godot}"
RUNTIME_DIR="/tmp/monkeymoon-godot-probe"

case "$RUNTIME_DIR" in
  /tmp/monkeymoon-godot-probe) rm -rf -- "$RUNTIME_DIR" ;;
  *) echo "refusing to clear unexpected runtime dir: $RUNTIME_DIR" >&2; exit 2 ;;
esac
mkdir -p "$RUNTIME_DIR/home/.local/share" "$RUNTIME_DIR/home/.config" "$RUNTIME_DIR/home/.cache"
export HOME="$RUNTIME_DIR/home"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_CACHE_HOME="$HOME/.cache"

if [ ! -x "$GODOT" ]; then echo "Godot binary not executable: $GODOT" >&2; exit 2; fi

run_godot() {
  local limit="$1"; shift
  if command -v timeout >/dev/null 2>&1; then
    timeout "$limit" "$GODOT" "$@"
  else
    "$GODOT" "$@"
  fi
}

OUT="$HERE/results.txt"
{
  echo "=== Godot 4.7.1 API probes ==="
  echo "utc: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "probe dir: $HERE"
  echo "godot binary: $GODOT"
  echo "isolated HOME: $HOME"
  echo "--- version ---"
  run_godot 30 --version 2>&1
  echo "VERSION_EXIT:$?"
  echo "--- import (one-shot; generates .uid sidecars) ---"
  run_godot 120 --headless --path "$HERE" --import 2>&1
  echo "IMPORT_EXIT:$?"
  for scene in \
    probe_01_clock_pause.tscn \
    probe_02_picking.tscn \
    probe_02b_ready_query.tscn \
    probe_02c_query_timing.tscn \
    probe_03_pin_joint.tscn \
    probe_04_rigidbody.tscn \
    probe_05_canvas.tscn \
    probe_06_json.tscn \
    probe_06b_json_edges.tscn \
    probe_07_input_device.tscn \
    probe_08_softbody_api.tscn; do
    echo "=== $scene ==="
    run_godot 90 --headless --path "$HERE" "res://$scene" 2>&1
    echo "EXIT:$?"
  done
} > "$OUT" 2>&1

echo "wrote $OUT"
grep -E "^(===|EXIT:|IMPORT_EXIT:|VERSION_EXIT:)" "$OUT"
