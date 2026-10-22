#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MANIFEST="$ROOT/tools/manifest.yml"
TOOLS_DIR="${TOOLS_DIR:-$HOME/tools}"
mkdir -p "$TOOLS_DIR"
[[ -f "$MANIFEST" ]] || exit 0
while IFS= read -r line || [[ -n "$line" ]]; do
  [[ -z "$line" || "$line" =~ ^# ]] && continue
  [[ "$line" =~ ^([a-zA-Z0-9_-]+):[[:space:]]*(.+)$ ]] || continue
  name="${BASH_REMATCH[1]}"; spec="${BASH_REMATCH[2]// /}"
  [[ "$spec" == "skip" || "$spec" == "manual" ]] && continue
  dest="$TOOLS_DIR/$name"
  [[ -x "$dest" || -f "$dest" ]] && echo "ok $name" && continue
  echo "warning: install $name manually from $spec -> $TOOLS_DIR" >&2
done <"$MANIFEST"
