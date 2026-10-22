---
name: fuse-conventional-commit
description: Generate and enforce Conventional Commits for Fuse repos with mandatory FUSE ticket IDs. Use when the user asks to commit, write a commit message, create a git commit, mentions /commit, or asks for conventional commit format.
---

# Fuse Conventional Commits

All commit messages MUST follow Conventional Commits AND include a FUSE ticket ID.

## Required format

Every commit subject MUST end with a FUSE ticket:

    type(optional-scope): short description FUSE-XXXX

Examples:
- feat(portal): add project filter FUSE-1234
- fix(proxy): stream assets from blob storage FUSE-1778
- chore(deps): bump react-hook-form FUSE-0000

Optional body and footer after a blank line.

## Rules

- FUSE-XXXX is REQUIRED in every commit message. Never commit without it.
- If the ticket is unknown, ask the user before committing.
- Use FUSE-0000 only when the user explicitly says there is no ticket.
- Description: imperative mood, lowercase, no trailing period.
- Keep the subject line at or under 72 characters including the ticket.
- Breaking changes: use type! prefix or BREAKING CHANGE footer.

## Types

| Type | Use for |
|------|---------|
| feat | New feature |
| fix | Bug fix |
| docs | Documentation only |
| refactor | Code change, no feature or fix |
| perf | Performance improvement |
| test | Tests only |
| build | Build system or dependencies |
| ci | CI/CD changes |
| chore | Maintenance, tooling |
| revert | Revert a prior commit |

## Multi-repo scoping

In the Fuse workspace (~/fuse):

1. Find which repo owns the changed files (nearest .git directory).
2. cd into that repo before any git commands.
3. Never commit from ~/fuse, pe-digitised-design/, or arup-emu/ roots.

## Workflow

1. Run git status and git diff (staged, or unstaged if nothing staged).
2. Pick type, scope, and description from the diff.
3. Confirm or ask for the FUSE ticket number.
4. Stage only relevant files.
5. Commit with the required format.

Example:

    git add <files>
    git commit -m "feat(portal): add project filter FUSE-1234"

## Never

- Commit without FUSE-XXXX in the message
- Use vague messages: fix stuff, wip, updates
- Commit secrets (.env, credentials, keys)
- Skip hooks (--no-verify) unless the user explicitly asks
