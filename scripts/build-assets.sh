#!/usr/bin/env bash
# Rejoue tous les scripts Sculta -> GLB + aperçu PNG (strict, multi-noeuds).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p assets/models/glb assets/models/previews
for src in assets/models/sculta/*.sculta; do
  name="$(basename "$src" .sculta)"
  echo "== $name"
  sculta eval --strict --scene \
    --out "assets/models/glb/$name.glb" \
    --render "assets/models/previews/$name.png" --view iso --size 640 \
    "$src"
done
