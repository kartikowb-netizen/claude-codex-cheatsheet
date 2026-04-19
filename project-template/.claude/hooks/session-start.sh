#!/usr/bin/env bash
# SessionStart hook — silently surfaces wiki/wiki/hot.md to Claude.
# Output goes into the session context as if Claude read it itself.
#
# Vault layout: project/wiki/ is the Obsidian vault root.
# Distilled content lives in project/wiki/wiki/ (vault-internal `wiki/` subfolder, upstream convention).
# So from the project root, the hot cache is at wiki/wiki/hot.md.

set -e

HOT="wiki/wiki/hot.md"

if [[ -f "$HOT" ]]; then
    echo "── Recent context ($HOT) ──"
    cat "$HOT"
    echo "── End recent context ──"
    echo
    echo "Restore this context. Do not re-summarize it unless the user asks."
else
    # Backwards-compatible fallback for projects still using the old session_handoff.md pattern.
    if [[ -f ".claude/session_handoff.md" ]]; then
        echo "── Legacy session handoff (.claude/session_handoff.md) ──"
        cat .claude/session_handoff.md
        echo "── End handoff ──"
        echo
        echo "Note: this project still uses the legacy session_handoff.md."
        echo "Migrate by moving its content into wiki/wiki/hot.md."
    fi
fi
