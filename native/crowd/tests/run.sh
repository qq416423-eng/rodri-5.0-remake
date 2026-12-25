#!/usr/bin/env bash
# Use a minimal project to test the installed library without loading game assets.
set -euo pipefail
cd "$(dirname "$0")"
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
mkdir "$temp/.godot"
printf 'config_version=5\n' > "$temp/project.godot"
printf 'res://native/crowd/crowd.gdextension\n' > "$temp/.godot/extension_list.cfg"
ln -s "$(cd ../.. && pwd)" "$temp/native"
cp charge.gd "$temp/"
"${GODOT:-godot43}" --headless --path "$temp" -s charge.gd
