#!/usr/bin/env bash
# Claude Code + Codex Workflow — Global Install (Mac/Linux)
#
# Installs:
#   - global/claude/* into ~/.claude/         (CLAUDE.md, settings.json, agents/, skills/)
#   - global/codex/*  into ~/.codex/          (AGENTS.md, config.toml, agents/, skills/)
#   - shared/engineering-standards.md into ~/.claude-codex/
#
# Preserves all user data (sessions, history, plans, auth, sqlite, caches).
# Backs up only files we will overwrite, into ~/.claude-codex/backups/<timestamp>/
#
# Idempotent. Safe to re-run after `git pull`.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$HOME/.claude-codex/backups/$TIMESTAMP"
STANDARDS_DIR="$HOME/.claude-codex"

log()  { printf "\033[36m[install]\033[0m %s\n" "$*"; }
warn() { printf "\033[33m[install]\033[0m %s\n" "$*" >&2; }
err()  { printf "\033[31m[install]\033[0m %s\n" "$*" >&2; }

backup_if_exists() {
    local path="$1"
    if [[ -e "$path" ]]; then
        local rel="${path#$HOME/}"
        local dest="$BACKUP_DIR/$rel"
        mkdir -p "$(dirname "$dest")"
        cp -R "$path" "$dest"
        log "  backed up $rel"
    fi
}

install_file() {
    local src="$1"
    local dest="$2"
    backup_if_exists "$dest"
    mkdir -p "$(dirname "$dest")"
    cp "$src" "$dest"
}

install_dir() {
    local src_dir="$1"
    local dest_dir="$2"
    backup_if_exists "$dest_dir"
    mkdir -p "$dest_dir"
    cp -R "$src_dir/." "$dest_dir/"
}

# Pre-flight checks
[[ -f "$REPO_ROOT/shared/engineering-standards.md" ]] || { err "Cannot find shared/engineering-standards.md. Are you running this from the right repo?"; exit 1; }
[[ -d "$REPO_ROOT/global/claude" ]] || { err "Cannot find global/claude/. Repo structure incomplete."; exit 1; }
[[ -d "$REPO_ROOT/global/codex" ]]  || { err "Cannot find global/codex/. Repo structure incomplete."; exit 1; }

log "Repo root: $REPO_ROOT"
log "Backup dir (only created if anything is overwritten): $BACKUP_DIR"
echo

# 1. Shared engineering standards
log "Installing canonical engineering standards into $STANDARDS_DIR/"
mkdir -p "$STANDARDS_DIR"
install_file "$REPO_ROOT/shared/engineering-standards.md" "$STANDARDS_DIR/engineering-standards.md"

# 2. Claude global
log "Installing Claude global config into ~/.claude/"
install_file "$REPO_ROOT/global/claude/CLAUDE.md"     "$HOME/.claude/CLAUDE.md"
install_file "$REPO_ROOT/global/claude/settings.json" "$HOME/.claude/settings.json"
mkdir -p "$HOME/.claude/agents" "$HOME/.claude/skills/commit"
install_file "$REPO_ROOT/global/claude/agents/document-agent.md"   "$HOME/.claude/agents/document-agent.md"
install_file "$REPO_ROOT/global/claude/skills/commit/SKILL.md"     "$HOME/.claude/skills/commit/SKILL.md"

# 3. Codex global
log "Installing Codex global config into ~/.codex/"
install_file "$REPO_ROOT/global/codex/AGENTS.md"    "$HOME/.codex/AGENTS.md"
install_file "$REPO_ROOT/global/codex/config.toml"  "$HOME/.codex/config.toml"
mkdir -p "$HOME/.codex/agents" "$HOME/.codex/skills/bug-analysis" "$HOME/.codex/skills/implementation-planner" "$HOME/.codex/skills/tradeoff-analyzer"
install_file "$REPO_ROOT/global/codex/agents/critic.toml"                          "$HOME/.codex/agents/critic.toml"
install_file "$REPO_ROOT/global/codex/skills/bug-analysis/SKILL.md"                "$HOME/.codex/skills/bug-analysis/SKILL.md"
install_file "$REPO_ROOT/global/codex/skills/implementation-planner/SKILL.md"      "$HOME/.codex/skills/implementation-planner/SKILL.md"
install_file "$REPO_ROOT/global/codex/skills/tradeoff-analyzer/SKILL.md"           "$HOME/.codex/skills/tradeoff-analyzer/SKILL.md"

echo
log "Install complete."

if [[ -d "$BACKUP_DIR" ]]; then
    log "Files that were overwritten are backed up at: $BACKUP_DIR"
else
    log "No existing files were overwritten — clean install."
fi

echo
cat <<'EOF'
─────────────────────────────────────────────────────────────────────
NEXT STEPS

1. Open Claude Code. Confirm the global CLAUDE.md loaded:
   $ claude
   Then ask: "What mode are you in?" (should mention BUILD mode)

2. Enable the recommended plugins in Claude Code (run in Claude):
   /plugins
   Enable: superpowers, claude-md-management, skill-creator,
           pyright-lsp, typescript-lsp, semgrep
   (settings.json already lists these — Claude will prompt to install)

3. Open Codex. Confirm AGENTS.md loaded:
   $ codex
   Then ask: "What mode are you in?" (should mention PLAN/REVIEW mode)

4. Bootstrap a project (run from the project's root):
   $ bash <repo>/project-template/init-project.sh
─────────────────────────────────────────────────────────────────────
EOF
