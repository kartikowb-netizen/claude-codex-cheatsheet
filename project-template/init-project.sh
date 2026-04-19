#!/usr/bin/env bash
# Claude Code + Codex Workflow — Project Bootstrap (Mac/Linux)
#
# Scaffolds a project with .claude/, .codex/, wiki/, and docs/ layout.
# Runs the wiki vault setup and prints graphify install instructions.
#
# Usage: bash project-template/init-project.sh [target-directory]
#        (defaults to current directory)

set -euo pipefail

TARGET="${1:-$PWD}"
TARGET="$(cd "$TARGET" && pwd)"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMPLATE="$REPO_ROOT/project-template"

log()  { printf "\033[36m[init-project]\033[0m %s\n" "$*"; }
warn() { printf "\033[33m[init-project]\033[0m %s\n" "$*" >&2; }
err()  { printf "\033[31m[init-project]\033[0m %s\n" "$*" >&2; }

copy_dir_safe() {
    # $1 = source dir, $2 = dest dir. Skips if dest exists, unless user approves overwrite.
    local src="$1"
    local dest="$2"
    if [[ -e "$dest" ]]; then
        read -r -p "  $dest already exists. Overwrite? [y/N] " ans
        if [[ ! "$ans" =~ ^[Yy]$ ]]; then
            log "  skipped $dest"
            return
        fi
    fi
    mkdir -p "$(dirname "$dest")"
    cp -R "$src" "$dest"
    log "  created $dest"
}

log "Target project: $TARGET"
log "Template source: $TEMPLATE"
echo

# 1. Verify target is a git repo
if [[ ! -d "$TARGET/.git" ]]; then
    warn "$TARGET is not a git repo. git features (git status, commit skill) will not work."
    read -r -p "Continue anyway? [y/N] " ans
    [[ "$ans" =~ ^[Yy]$ ]] || { log "Aborted."; exit 0; }
fi

# 2. Verify global install ran
if [[ ! -f "$HOME/.claude-codex/engineering-standards.md" ]]; then
    err "Global install not found. Run: bash $REPO_ROOT/global/install.sh first."
    exit 1
fi

# 3-6. Copy the template folders
log "Copying template scaffold into $TARGET..."
copy_dir_safe "$TEMPLATE/.claude" "$TARGET/.claude"
copy_dir_safe "$TEMPLATE/.codex"  "$TARGET/.codex"
copy_dir_safe "$TEMPLATE/wiki"    "$TARGET/wiki"
if [[ ! -d "$TARGET/docs" ]]; then
    copy_dir_safe "$TEMPLATE/docs" "$TARGET/docs"
else
    mkdir -p "$TARGET/docs/plans" "$TARGET/docs/reviews"
    log "  ensured docs/plans and docs/reviews exist (existing docs/ preserved)"
fi

# 7. Run the wiki vault Obsidian setup
if [[ -x "$TARGET/wiki/bin/setup-vault.sh" ]]; then
    log "Running wiki vault Obsidian setup..."
    (cd "$TARGET/wiki" && bash bin/setup-vault.sh) || warn "setup-vault.sh exited non-zero — check output above"
else
    warn "wiki/bin/setup-vault.sh not found or not executable — skipping"
fi

# 8. (No multi-agent symlink needed — wiki skills now live in .claude/skills/ and .codex/skills/ directly,
#    auto-discovered by each tool from the project's standard skill folders.)

# 9. Graphify install (if command exists)
if command -v graphify >/dev/null 2>&1; then
    log "Installing graphify skill into this project..."
    (cd "$TARGET" && graphify install) || warn "graphify install failed — run manually later"
    log "To enable graphify for Codex as well:  cd $TARGET && graphify install --platform codex"
else
    warn "graphify not found in PATH. Install with:  pip install graphifyy && graphify install"
    warn "Then run from project root:  graphify install  (and optionally: graphify install --platform codex)"
fi

# 10. Append to .gitignore (create if missing)
GITIGNORE="$TARGET/.gitignore"
touch "$GITIGNORE"
for entry in "wiki/.raw/" "graphify-out/" ".claude/settings.local.json"; do
    if ! grep -qxF "$entry" "$GITIGNORE" 2>/dev/null; then
        echo "$entry" >> "$GITIGNORE"
        log "  added to .gitignore: $entry"
    fi
done

echo
log "Project bootstrap complete."
echo
cat <<EOF
─────────────────────────────────────────────────────────────────────
NEXT STEPS

1. Open the project root in Obsidian:
   $ open -a Obsidian "$TARGET"
   (Or: Obsidian → Manage Vaults → Open folder as vault → select $TARGET)

2. Customize the project stubs:
   - $TARGET/.claude/CLAUDE.md    (stack, commands, project name)
   - $TARGET/.codex/AGENTS.md     (same)
   - $TARGET/.claude/rules/stack.md.example  →  rename to stack.md and adapt

3. Open Claude Code in the project and scaffold the wiki:
   $ cd $TARGET && claude
   Then in Claude, type: /wiki

4. After committing some initial code, build the graphify graph:
   $ cd $TARGET && /graphify .     (inside Claude)

5. Drop sources into $TARGET/wiki/.raw/ and ingest them:
   Tell Claude: "ingest [filename]"
─────────────────────────────────────────────────────────────────────
EOF
