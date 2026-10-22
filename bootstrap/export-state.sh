#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
INCLUDE_CURSOR=0
CURATED_BREW=1

usage() {
  cat <<'EOF'
Usage: export-state.sh [options]

  --include-cursor   Export cursor/extensions.txt when cursor CLI exists
  --full-brew-dump   Write raw brew bundle dump (default: curated Brewfile.linux)
  -h, --help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --include-cursor) INCLUDE_CURSOR=1 ;;
    --full-brew-dump) CURATED_BREW=0 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown: $1" >&2; exit 1 ;;
  esac
  shift
done

log() { printf '==> %s\n' "$*"; }

FORBIDDEN_PREFIXES=(
  "$HOME/pe-digitised-design"
  "$HOME/fuse"
  "$HOME/.cursor/worktrees"
  "$HOME/.cursor/projects"
)

assert_safe_path() {
  local p=$1
  for bad in "${FORBIDDEN_PREFIXES[@]}"; do
    [[ "$p" == "$bad"* ]] && return 1
  done
  return 0
}

sanitize_zshrc() {
  local src=$1 dest=$2
  sed \
    -e "s|/home/tishrichardson|$HOME|g" \
    -e 's|eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv zsh)"|eval "$(brew shellenv zsh)"|g' \
    -e 's|/home/linuxbrew/.linuxbrew/opt/nvm|$(brew --prefix)/opt/nvm|g' \
    -e '/alias cursor-home=/d' \
    -e 's|export BROWSER=wslview   export BROWSER=winbrowser|[[ -n "${WSL_DISTRO_NAME:-}" ]] \&\& export BROWSER=wslview|' \
    "$src" >"$dest"
  # Fix nvm paths literally if sed left brew --prefix unexpanded in [ -s ] lines
  python3 - "$dest" <<'PY'
import re, sys
p = sys.argv[1]
text = open(p).read()
text = re.sub(
    r'\[ -s "\$\(brew --prefix\)/opt/nvm/nvm.sh" \]',
    '[ -s "$(brew --prefix)/opt/nvm/nvm.sh" ]',
    text,
)
text = re.sub(
    r'\[ -s "\$\(brew --prefix\)/opt/nvm/etc/bash_completion.d/nvm" \]',
    '[ -s "$(brew --prefix)/opt/nvm/etc/bash_completion.d/nvm" ]',
    text,
)
if 'zsh-autosuggestions' not in text:
    text += '\n# Brew-installed autosuggestions\n[[ -f "$(brew --prefix 2>/dev/null)/share/zsh-autosuggestions/zsh-autosuggestions.zsh" ]] && \\\n  source "$(brew --prefix)/share/zsh-autosuggestions/zsh-autosuggestions.zsh"\n'
open(p, 'w').write(text)
PY
}

skill_name_from_file() {
  local f=$1
  python3 - "$f" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r'^name:\s*(\S+)', text, re.M)
print(m.group(1) if m else "")
PY
}

export_skills() {
  local dest_root="$DOTFILES_ROOT/skills/skills"
  mkdir -p "$dest_root"
  find "$DOTFILES_ROOT/skills/skills" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null || true
  mkdir -p "$dest_root"

  declare -A seen
  local sources=("$HOME/.cursor/skills" "$HOME/.agents/skills" "$HOME/.claude/skills")
  local src name target
  for base in "${sources[@]}"; do
    [[ -d "$base" ]] || continue
    assert_safe_path "$base" || continue
    while IFS= read -r -d '' skill_dir; do
      [[ -f "$skill_dir/SKILL.md" ]] || continue
      name="$(skill_name_from_file "$skill_dir/SKILL.md")"
      [[ -n "$name" ]] || name="$(basename "$skill_dir")"
      if [[ -n "${seen[$name]:-}" ]]; then
        log "skill conflict: $name (keeping ${seen[$name]}, skip $skill_dir)"
        continue
      fi
      seen[$name]=1
      target="$dest_root/$name"
      mkdir -p "$target"
      cp -a "$skill_dir/." "$target/"
      log "skill: $name from $skill_dir"
    done < <(find "$base" -mindepth 1 -maxdepth 1 -type d -print0 2>/dev/null)
  done
}

export_brewfile() {
  command -v brew >/dev/null 2>&1 || { echo "brew not found"; return 0; }
  local out="$DOTFILES_ROOT/Brewfile.linux"
  if [[ "$CURATED_BREW" -eq 0 ]]; then
    brew bundle dump --describe --force --file="$out"
    return 0
  fi
  cat >"$out" <<'BREW'
# Curated Linux/WSL CLI tools (edit after --full-brew-dump if needed)
tap "atlassian/acli", trusted: true

brew "awscli"
brew "codecov-cli"
brew "dotnet"
brew "dvm"
brew "gh"
brew "git"
brew "gitleaks"
brew "jq"
brew "nvm"
brew "pandoc"
brew "pnpm"
brew "stow"
brew "tfenv"
brew "zsh-autosuggestions"
brew "atlassian/acli/acli"

cask "sonarqube-cli"
BREW
  log "Wrote curated $out"
}

export_vscode() {
  mkdir -p "$DOTFILES_ROOT/vscode"
  if command -v code >/dev/null 2>&1; then
    code --list-extensions | sort >"$DOTFILES_ROOT/vscode/extensions.txt"
    log "vscode/extensions.txt ($(wc -l <"$DOTFILES_ROOT/vscode/extensions.txt") lines)"
  fi
  local udir
  if [[ "$(uname -s)" == Darwin ]]; then
    udir="$HOME/Library/Application Support/Code/User"
  else
    udir="$HOME/.config/Code/User"
  fi
  assert_safe_path "$udir" || return 0
  for f in settings.json keybindings.json; do
    if [[ -f "$udir/$f" ]]; then
      cp "$udir/$f" "$DOTFILES_ROOT/vscode/$f"
      log "vscode/$f"
    fi
  done
}

export_cursor_ext() {
  [[ "$INCLUDE_CURSOR" -eq 1 ]] || return 0
  mkdir -p "$DOTFILES_ROOT/cursor"
  command -v cursor >/dev/null 2>&1 || { log "cursor CLI not found; skip"; return 0; }
  cursor --list-extensions | sort >"$DOTFILES_ROOT/cursor/extensions.txt"
  log "cursor/extensions.txt"
}

export_nvmrc() {
  if [[ -f "$HOME/.nvm/alias/default" ]]; then
    cp "$HOME/.nvm/alias/default" "$DOTFILES_ROOT/.nvmrc" 2>/dev/null || true
  fi
  [[ -f "$DOTFILES_ROOT/.nvmrc" ]] || echo "lts/*" >"$DOTFILES_ROOT/.nvmrc"
  log ".nvmrc"
}

export_zshrc() {
  [[ -f "$HOME/.zshrc" ]] || return 0
  mkdir -p "$DOTFILES_ROOT/home"
  sanitize_zshrc "$HOME/.zshrc" "$DOTFILES_ROOT/home/.zshrc"
  log "home/.zshrc (sanitized)"
}

log "Exporting to $DOTFILES_ROOT"
export_brewfile
export_zshrc
export_nvmrc
export_vscode
export_cursor_ext
export_skills
log "Done. Review, commit locally, push to your remote when ready."
