# Claude Code + Codex Workflow — Global Install (Windows / PowerShell)
#
# Installs:
#   - global/claude/* into $HOME/.claude/         (CLAUDE.md, settings.json, agents/, skills/)
#   - global/codex/*  into $HOME/.codex/          (AGENTS.md, config.toml, agents/, skills/)
#   - shared/engineering-standards.md into $HOME/.claude-codex/
#
# Preserves all user data (sessions, history, plans, auth, sqlite, caches).
# Backs up only files we overwrite, into $HOME/.claude-codex/backups/<timestamp>/
#
# Idempotent. Safe to re-run after `git pull`.

$ErrorActionPreference = 'Stop'

$RepoRoot     = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$Timestamp    = Get-Date -Format 'yyyyMMdd-HHmmss'
$BackupDir    = Join-Path $HOME ".claude-codex/backups/$Timestamp"
$StandardsDir = Join-Path $HOME ".claude-codex"

function Log  { param($msg) Write-Host "[install] $msg" -ForegroundColor Cyan }
function Warn { param($msg) Write-Host "[install] $msg" -ForegroundColor Yellow }
function Err  { param($msg) Write-Host "[install] $msg" -ForegroundColor Red }

function Backup-IfExists {
    param([string]$Path)
    if (Test-Path $Path) {
        $rel  = $Path.Substring($HOME.Length).TrimStart('\','/')
        $dest = Join-Path $BackupDir $rel
        New-Item -ItemType Directory -Force -Path (Split-Path $dest -Parent) | Out-Null
        Copy-Item -Recurse -Force $Path $dest
        Log "  backed up $rel"
    }
}

function Install-File {
    param([string]$Src, [string]$Dest)
    Backup-IfExists -Path $Dest
    New-Item -ItemType Directory -Force -Path (Split-Path $Dest -Parent) | Out-Null
    Copy-Item -Force $Src $Dest
}

# Pre-flight
if (-not (Test-Path (Join-Path $RepoRoot 'shared/engineering-standards.md'))) {
    Err "Cannot find shared/engineering-standards.md. Are you running this from the right repo?"
    exit 1
}
if (-not (Test-Path (Join-Path $RepoRoot 'global/claude'))) {
    Err "Cannot find global/claude/. Repo structure incomplete."
    exit 1
}
if (-not (Test-Path (Join-Path $RepoRoot 'global/codex'))) {
    Err "Cannot find global/codex/. Repo structure incomplete."
    exit 1
}

Log "Repo root: $RepoRoot"
Log "Backup dir (only created if anything is overwritten): $BackupDir"
Write-Host ""

# 1. Shared engineering standards
Log "Installing canonical engineering standards into $StandardsDir/"
New-Item -ItemType Directory -Force -Path $StandardsDir | Out-Null
Install-File "$RepoRoot/shared/engineering-standards.md" "$StandardsDir/engineering-standards.md"

# 2. Claude global
Log "Installing Claude global config into $HOME/.claude/"
Install-File "$RepoRoot/global/claude/CLAUDE.md"     "$HOME/.claude/CLAUDE.md"
Install-File "$RepoRoot/global/claude/settings.json" "$HOME/.claude/settings.json"
Install-File "$RepoRoot/global/claude/agents/document-agent.md" "$HOME/.claude/agents/document-agent.md"
Install-File "$RepoRoot/global/claude/skills/commit/SKILL.md"   "$HOME/.claude/skills/commit/SKILL.md"

# 3. Codex global
Log "Installing Codex global config into $HOME/.codex/"
Install-File "$RepoRoot/global/codex/AGENTS.md"   "$HOME/.codex/AGENTS.md"
Install-File "$RepoRoot/global/codex/config.toml" "$HOME/.codex/config.toml"
Install-File "$RepoRoot/global/codex/agents/critic.toml"                          "$HOME/.codex/agents/critic.toml"
Install-File "$RepoRoot/global/codex/skills/bug-analysis/SKILL.md"                "$HOME/.codex/skills/bug-analysis/SKILL.md"
Install-File "$RepoRoot/global/codex/skills/implementation-planner/SKILL.md"      "$HOME/.codex/skills/implementation-planner/SKILL.md"
Install-File "$RepoRoot/global/codex/skills/tradeoff-analyzer/SKILL.md"           "$HOME/.codex/skills/tradeoff-analyzer/SKILL.md"

Write-Host ""
Log "Install complete."

if (Test-Path $BackupDir) {
    Log "Files that were overwritten are backed up at: $BackupDir"
} else {
    Log "No existing files were overwritten — clean install."
}

Write-Host @"

─────────────────────────────────────────────────────────────────────
NEXT STEPS

1. Open Claude Code. Confirm the global CLAUDE.md loaded:
   > claude
   Then ask: 'What mode are you in?' (should mention BUILD mode)

2. Enable the recommended plugins in Claude Code (run in Claude):
   /plugins
   Enable: superpowers, claude-md-management, skill-creator,
           pyright-lsp, typescript-lsp, semgrep

3. Open Codex. Confirm AGENTS.md loaded:
   > codex
   Then ask: 'What mode are you in?' (should mention PLAN/REVIEW mode)

4. Bootstrap a project (run from the project's root):
   > bash <repo>/project-template/init-project.sh
   (Or use WSL on Windows for the project bootstrap script.)
─────────────────────────────────────────────────────────────────────
"@
