#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

if [ -z "${GODOT_BIN:-}" ]; then
  if command -v godot >/dev/null 2>&1; then
    GODOT_BIN="godot"
  elif [ -x ".local/godot/Godot_v4.7.2-stable_win64_console.exe" ]; then
    GODOT_BIN=".local/godot/Godot_v4.7.2-stable_win64_console.exe"
  else
    echo "Godot not found. Install Godot 4.3+ and put it on PATH, or set GODOT_BIN." >&2
    exit 127
  fi
fi

if [ ! -d ".godot" ]; then
  echo "First run: importing project..."
  "$GODOT_BIN" --headless --path . --import >/dev/null 2>&1 || true
fi

"$GODOT_BIN" --headless --path . --script res://tests/run_tests.gd

if ! "$GODOT_BIN" --headless --path . --script res://tools/check_scene.gd; then
  echo "check_scene failed once — retrying after a fresh --import (a new class_name script may need it)..."
  "$GODOT_BIN" --headless --path . --import >/dev/null 2>&1 || true
  "$GODOT_BIN" --headless --path . --script res://tools/check_scene.gd
fi
