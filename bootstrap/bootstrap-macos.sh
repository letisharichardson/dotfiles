#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

parse_bootstrap_args "$@"

[[ "$(detect_os)" == macos ]] || die "bootstrap-macos.sh is for macOS only"

log "macOS bootstrap (dotfiles: $DOTFILES_ROOT)"

if [[ "$SKIP_BREW" -eq 0 ]]; then
  ensure_homebrew_macos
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
print_checklist
