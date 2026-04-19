#!/usr/bin/env bash
# Claude Code + Codex Workflow — Global Uninstall (Mac/Linux)
#
# Removes only files this repo installed. User data (sessions, history,
# plans, auth, sqlite, caches) is left untouched.
#
# If a backup exists from the most recent install, offers to restore from it.

set -euo pipefail

BACKUP_ROOT="$HOME/.claude-codex/backups"
STANDARDS_DIR="$HOME/.claude-codex"

log()  { printf "\033[36m[uninstall]\033[0m %s\n" "$*"; }
warn() { printf "\033[33m[uninstall]\033[0m %s\n" "$*" >&2; }

# Files this repo owns (relative to ~/)
OWNED_FILES=(
    ".claude/CLAUDE.md"
    ".claude/settings.json"
    ".claude/agents/document-agent.md"
    ".claude/skills/commit/SKILL.md"
    ".codex/AGENTS.md"
    ".codex/config.toml"
    ".codex/agents/critic.toml"
    ".codex/skills/bug-analysis/SKILL.md"
    ".codex/skills/implementation-planner/SKILL.md"
    ".codex/skills/tradeoff-analyzer/SKILL.md"
    ".claude-codex/engineering-standards.md"
)

log "About to remove these files (only):"
for f in "${OWNED_FILES[@]}"; do
    printf "  - ~/%s\n" "$f"
done
echo
read -r -p "Continue? [y/N] " confirm
[[ "$confirm" =~ ^[Yy]$ ]] || { log "Aborted."; exit 0; }

for f in "${OWNED_FILES[@]}"; do
    full="$HOME/$f"
    if [[ -f "$full" ]]; then
        rm "$full"
        log "  removed $f"
    fi
done

# Optional restore from most recent backup
if [[ -d "$BACKUP_ROOT" ]]; then
    latest="$(ls -1t "$BACKUP_ROOT" 2>/dev/null | head -n1 || true)"
    if [[ -n "$latest" ]]; then
        echo
        read -r -p "Restore previous config from backup $latest? [y/N] " restore
        if [[ "$restore" =~ ^[Yy]$ ]]; then
            cp -R "$BACKUP_ROOT/$latest/." "$HOME/"
            log "Restored from $BACKUP_ROOT/$latest"
        fi
    fi
fi

log "Uninstall complete."
