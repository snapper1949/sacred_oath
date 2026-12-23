#!/usr/bin/env bash
# Requires the matching 4.8.stable editor and Web export templates.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="${GODOT_BIN:-godot}"
mkdir -p build/web
touch build/.gdignore
"$GODOT_BIN" --headless --path . --editor --import --quit
"$GODOT_BIN" --headless --path . --export-release Web build/web/index.html
for file in index.html index.js index.wasm index.pck; do
  test -s "build/web/$file" || { echo "Missing export: $file" >&2; exit 1; }
done
# No Jekyll processing; serve generated Godot files verbatim.
touch build/web/.nojekyll
