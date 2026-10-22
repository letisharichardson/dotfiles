#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

parse_bootstrap_args "$@"

case "$(detect_os)" in
  wsl|linux) ;;
  *) die "bootstrap-linux.sh is for Linux/WSL only (use bootstrap-macos.sh on macOS)" ;;
esac

log "Linux/WSL bootstrap (dotfiles: $DOTFILES_ROOT)"

if [[ "$SKIP_BREW" -eq 0 ]]; then
  if ! command -v brew >/dev/null 2>&1; then
    run sudo apt-get update -qq || true
    run sudo apt-get install -y build-essential procps curl file git || true
    ensure_homebrew_linux
  fi
  shellenv_eval
  brew_bundle_install
fi

shellenv_eval
install_oh_my_zsh
stow_package "$HOME" home
stow_package "$HOME" git
stow_package "$HOME/.cursor" skills
install_nvm_node
install_tfenv_versions
install_tools_manifest
install_editor_extensions

if [[ "$DRY_RUN" -eq 0 ]] && [[ "$(detect_os)" == wsl || "$(detect_os)" == linux ]]; then
  if command -v zsh >/dev/null 2>&1 && [[ "${SHELL:-}" != *zsh* ]]; then
    warn "Default shell is not zsh; run: chsh -s $(command -v zsh)"
  fi
fi

print_checklist
