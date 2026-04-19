#!/usr/bin/env bash
# PostToolUse hook — auto-format files Claude edited.
# Silently no-ops if the relevant formatter isn't installed.
# Receives the edited file path as $1 (or via $CLAUDE_FILE env var).

set -e

FILE="${1:-${CLAUDE_FILE:-}}"
[[ -z "$FILE" || ! -f "$FILE" ]] && exit 0

case "$FILE" in
    *.py)
        command -v ruff >/dev/null 2>&1 && ruff format "$FILE" >/dev/null 2>&1 || true
        ;;
    *.ts|*.tsx|*.js|*.jsx|*.json|*.md|*.css|*.html|*.yml|*.yaml)
        command -v prettier >/dev/null 2>&1 && prettier --write "$FILE" >/dev/null 2>&1 || true
        ;;
    *.go)
        command -v gofmt >/dev/null 2>&1 && gofmt -w "$FILE" >/dev/null 2>&1 || true
        ;;
    *.rs)
        command -v rustfmt >/dev/null 2>&1 && rustfmt "$FILE" >/dev/null 2>&1 || true
        ;;
esac

exit 0
