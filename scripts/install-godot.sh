#!/usr/bin/env bash
set -euo pipefail
v=4.4.1-stable
name="Godot_v${v}"
url="https://github.com/godotengine/godot-builds/releases/download/$v"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
for f in "${name}_linux.x86_64.zip" "${name}_export_templates.tpz" SHA512-SUMS.txt; do
  curl -fL --retry 3 "$url/$f" -o "$f"
done
for f in "${name}_linux.x86_64.zip" "${name}_export_templates.tpz"; do
  grep -F " $f" SHA512-SUMS.txt | sha512sum -c -
done
unzip -q "${name}_linux.x86_64.zip"
install -m 755 "${name}_linux.x86_64" "$RUNNER_TEMP/godot"
dir="$HOME/.local/share/godot/export_templates/4.4.1.stable"
mkdir -p "$dir"
unzip -q "${name}_export_templates.tpz" 'templates/windows_release_x86_64.exe' 'templates/linux_release.x86_64' 'templates/version.txt'
mv templates/* "$dir/"
echo "$RUNNER_TEMP" >> "$GITHUB_PATH"
