#!/usr/bin/env bash
# shellcheck disable=SC2034
set -euo pipefail

DOTFILES_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

DRY_RUN=0
SKIP_BREW=0
SKIP_OMZ=0
SKIP_VSCODE=0
INSTALL_CURSOR=0
FORCE_EDITOR_SETTINGS=0

log() { printf '==> %s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

run() {
  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf '[dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

parse_bootstrap_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --dry-run) DRY_RUN=1 ;;
      --skip-brew) SKIP_BREW=1 ;;
      --skip-omz) SKIP_OMZ=1 ;;
      --skip-vscode) SKIP_VSCODE=1 ;;
      --cursor) INSTALL_CURSOR=1 ;;
      --force-editor-settings) FORCE_EDITOR_SETTINGS=1 ;;
      -h|--help) usage_bootstrap; exit 0 ;;
      *) die "unknown option: $1 (try --help)" ;;
    esac
    shift
  done
}

usage_bootstrap() {
  cat <<'EOF'
Usage: bootstrap-linux.sh | bootstrap-macos.sh [options]

  --dry-run                  Print actions without executing
  --skip-brew                Skip Homebrew bundle install
  --skip-omz                 Skip Oh My Zsh install
  --skip-vscode              Skip VS Code extensions and settings
  --cursor                   Also install Cursor extensions (app/CLI not installed here)
  --force-editor-settings    Overwrite VS Code User settings/keybindings
EOF
}

detect_os() {
  case "$(uname -s)" in
    Darwin) echo macos ;;
    Linux)
      if grep -qi microsoft /proc/version 2>/dev/null; then echo wsl; else echo linux; fi
      ;;
    *) die "unsupported OS: $(uname -s)" ;;
  esac
}

brewfile_for_os() {
  case "$(detect_os)" in
    macos) echo "$DOTFILES_ROOT/Brewfile.macos" ;;
    *) echo "$DOTFILES_ROOT/Brewfile.linux" ;;
  esac
}

ensure_stow() {
  command -v stow >/dev/null 2>&1 && return 0
  log "Installing GNU Stow"
  if command -v brew >/dev/null 2>&1; then run brew install stow
  elif command -v apt-get >/dev/null 2>&1; then run sudo apt-get update -qq; run sudo apt-get install -y stow
  else die "stow not found; install GNU Stow manually"; fi
}

stow_package() {
  local target=$1 package=$2
  [[ -d "$DOTFILES_ROOT/$package" ]] || return 0
  ensure_stow
  log "Stowing $package -> $target"
  run stow -d "$DOTFILES_ROOT" -t "$target" "$package"
}

install_oh_my_zsh() {
  [[ "$SKIP_OMZ" -eq 1 ]] && return 0
  [[ -f "${ZSH:-$HOME/.oh-my-zsh}/oh-my-zsh.sh" ]] && { log "Oh My Zsh already installed"; return 0; }
  log "Installing Oh My Zsh"
  run env RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
}

ensure_homebrew_linux() {
  command -v brew >/dev/null 2>&1 && return 0
  log "Installing Homebrew (Linux)"
  run /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
}

ensure_homebrew_macos() {
  command -v brew >/dev/null 2>&1 && return 0
  xcode-select -p >/dev/null 2>&1 || die "Install Xcode CLT: xcode-select --install"
  log "Installing Homebrew (macOS)"
  run /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
}

brew_bundle_install() {
  [[ "$SKIP_BREW" -eq 1 ]] && return 0
  local file; file="$(brewfile_for_os)"
  [[ -f "$file" ]] || die "missing $file"
  log "brew bundle install --file=$file"
  run brew bundle install --file="$file"
}

shellenv_eval() {
  command -v brew >/dev/null 2>&1 && eval "$(brew shellenv "${SHELL##*/}")"
}

vscode_user_dir() {
  [[ "$(uname -s)" == Darwin ]] && echo "$HOME/Library/Application Support/Code/User" || echo "$HOME/.config/Code/User"
}

deploy_vscode_settings() {
  local dest; dest="$(vscode_user_dir)"
  mkdir -p "$dest"
  for f in settings.json keybindings.json; do
    local src="$DOTFILES_ROOT/vscode/$f"
    [[ -f "$src" ]] || continue
    if [[ -f "$dest/$f" && "$FORCE_EDITOR_SETTINGS" -eq 0 ]]; then
      log "Keeping existing $dest/$f (use --force-editor-settings to overwrite)"
    else
      log "Installing $dest/$f"
      run cp "$src" "$dest/$f"
    fi
  done
}

install_nvm_node() {
  [[ -f "$DOTFILES_ROOT/.nvmrc" ]] || return 0
  shellenv_eval
  export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
  local bp; bp="$(brew --prefix 2>/dev/null || true)"
  [[ -n "$bp" && -s "$bp/opt/nvm/nvm.sh" ]] && . "$bp/opt/nvm/nvm.sh"
  command -v nvm >/dev/null 2>&1 || { warn "nvm not loaded; open a new shell after bootstrap"; return 0; }
  log "nvm install (from .nvmrc)"
  run nvm install
}

install_tfenv_versions() {
  local list="$DOTFILES_ROOT/terraform/version-list"
  [[ -f "$list" ]] || return 0
  command -v tfenv >/dev/null 2>&1 || { warn "tfenv not installed; skip terraform versions"; return 0; }
  while IFS= read -r ver || [[ -n "$ver" ]]; do
    [[ -z "$ver" || "$ver" =~ ^# ]] && continue
    log "tfenv install $ver"
    run tfenv install "$ver"
  done <"$list"
}

install_tools_manifest() {
  local script="$DOTFILES_ROOT/tools/install-tools.sh"
  [[ -f "$script" ]] || return 0
  log "Installing tools from manifest"
  run bash "$script"
}

install_editor_extensions() {
  local script="$DOTFILES_ROOT/editors/install-extensions.sh"
  [[ -f "$script" ]] || return 0
  [[ "$SKIP_VSCODE" -eq 0 ]] && { run bash "$script" --vscode; deploy_vscode_settings; }
  [[ "$INSTALL_CURSOR" -eq 1 ]] && run bash "$script" --cursor
}

print_checklist() {
  cat <<EOF

--- Verification checklist ---
  brew doctor
  gh auth status
  node -v
  terraform version 2>/dev/null || true
  code --list-extensions 2>/dev/null | head
EOF
  [[ "$INSTALL_CURSOR" -eq 1 ]] && echo "  cursor --list-extensions 2>/dev/null | head"
  echo "  Open a new zsh session (sunrise theme)"
}
