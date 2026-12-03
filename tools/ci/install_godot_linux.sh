#!/usr/bin/env bash
# Install the pinned Godot editor (Linux x86_64) into <dest> and verify it against the official SHA512-SUMS.txt.
# Usage: tools/ci/install_godot_linux.sh <dest-dir>   -> <dest-dir>/godot
# Idempotent: does nothing when <dest-dir>/godot already exists (cache hit).
set -euo pipefail
DEST="${1:?usage: install_godot_linux.sh <dest-dir>}"
TAG="${GODOT_TAG:-4.7.2-stable}"
ZIP="Godot_v${TAG}_linux.x86_64.zip"
if [ -x "$DEST/godot" ]; then echo "Godot already present in $DEST"; exit 0; fi
mkdir -p "$DEST"
cd "$DEST"
BASE="https://github.com/godotengine/godot/releases/download/$TAG"
curl -fsSL --retry 3 -o "$ZIP" "$BASE/$ZIP"
curl -fsSL --retry 3 -o SHA512-SUMS.txt "$BASE/SHA512-SUMS.txt"
# Fails when the zip has no line in the official checksum file, or the hash differs.
grep -F " $ZIP" SHA512-SUMS.txt | sha512sum -c -
unzip -q -o "$ZIP"
mv "Godot_v${TAG}_linux.x86_64" godot
chmod +x godot
rm -f "$ZIP"
