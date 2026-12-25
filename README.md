# dotfiles

My [Claude Code](https://claude.com/claude-code) settings and status line, managed with [chezmoi](https://www.chezmoi.io).

| Repo file | Installed as |
|---|---|
| `dot_claude/settings.json` | `~/.claude/settings.json` |
| `dot_claude/executable_statusline.sh` | `~/.claude/statusline.sh` (needs `jq`) |

## Use on a new computer

```sh
chezmoi init GHuyHuynh
chezmoi diff    # review first: apply replaces existing files
chezmoi apply
```

## Save changes

```sh
chezmoi re-add
chezmoi git diff
```

This repo is public. Never put tokens in `settings.json`. `.gitignore` is an allowlist, so new files must be listed there.
Git hooks are not cloned, so set up the `gitleaks` pre-commit hook again on each computer.
