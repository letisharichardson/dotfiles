# dotfiles

Machine setup only: shell, Homebrew, VS Code, optional Cursor extensions, personal Agent Skills, and CLI tools. No work repo clones or workspace data.

## New laptop

1. Clone **your** private remote (you create the empty repo and push this tree manually).
2. **Linux / WSL:** `./bootstrap/bootstrap-linux.sh`
3. **macOS:** `./bootstrap/bootstrap-macos.sh`
4. Optional Cursor extensions after installing Cursor: re-run with `--cursor`
5. Authenticate separately: `gh auth login`, Azure/AWS, SSH keys, corporate apps.

### Bootstrap flags

- `--dry-run` — print steps only
- `--skip-brew` / `--skip-omz` / `--skip-vscode`
- `--cursor` — install Cursor extensions from `cursor/extensions.txt`
- `--force-editor-settings` — overwrite VS Code User settings

## Refresh from an old machine

```bash
./bootstrap/export-state.sh              # VS Code + skills + brew manifest
./bootstrap/export-state.sh --include-cursor
./bootstrap/export-state.sh --full-brew-dump   # raw brew bundle dump
```

Commit locally and push when ready.

## Layout

| Path | Purpose |
|------|---------|
| `home/.zshrc` | Oh My Zsh (sunrise), plugins, brew, nvm |
| `Brewfile.linux` / `Brewfile.macos` | Homebrew CLI tools |
| `vscode/` | Extensions list + User settings |
| `cursor/` | Optional Cursor extensions (`--cursor`) |
| `skills/skills/` | Personal skills → stow to `~/.cursor/skills/` |
| `tools/manifest.yml` | Manual installs under `~/tools` |

## Publishing (manual)

```bash
cd ~/dotfiles
git init   # if not already
git add .
git commit -m "chore: initial dotfiles bootstrap"
git remote add origin git@github.com:YOU/dotfiles.git
git push -u origin main
```

## Not automated

- Cloning application git repos or monorepos
- Project `.cursor/`, `.code-workspace`, repo-local VS Code config
- Secrets, SSH/GPG, MDM-managed Windows apps (use winget separately on Arup laptops)
- Installing the Cursor app (install manually, then `--cursor`)

## Skills

Personal skills are consolidated under `skills/skills/` and linked with GNU Stow. Plugin skills (PostHog, Cloudflare, etc.) remain managed by Cursor plugins.

After bootstrap, you may remove duplicate copies under `~/.claude/skills/` and `~/.agents/skills/` if everything works from `~/.cursor/skills/`.
