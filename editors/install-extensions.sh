#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DO_VSCODE=0
DO_CURSOR=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --vscode) DO_VSCODE=1 ;;
    --cursor) DO_CURSOR=1 ;;
    -h|--help) echo "Usage: $0 [--vscode] [--cursor]"; exit 0 ;;
    *) echo "unknown: $1" >&2; exit 1 ;;
  esac
  shift
done
[[ "$DO_VSCODE" -eq 0 && "$DO_CURSOR" -eq 0 ]] && DO_VSCODE=1
install_list() {
  local cli=$1 list=$2
  command -v "$cli" >/dev/null 2>&1 || { echo "warning: $cli not found" >&2; return 0; }
  [[ -f "$list" ]] || { echo "warning: missing $list" >&2; return 0; }
  while IFS= read -r ext || [[ -n "$ext" ]]; do
    [[ -z "$ext" || "$ext" =~ ^# ]] && continue
    echo "Installing $ext via $cli..."
    "$cli" --install-extension "$ext" --force
  done <"$list"
}
[[ "$DO_VSCODE" -eq 1 ]] && install_list code "$ROOT/vscode/extensions.txt"
[[ "$DO_CURSOR" -eq 1 ]] && install_list cursor "$ROOT/cursor/extensions.txt"
echo Done.
