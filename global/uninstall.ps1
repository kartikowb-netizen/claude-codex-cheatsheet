# Claude Code + Codex Workflow — Global Uninstall (Windows / PowerShell)
#
# Removes only files this repo installed. User data is preserved.
# Optionally restores from the most recent backup.

$ErrorActionPreference = 'Stop'

$BackupRoot = Join-Path $HOME '.claude-codex/backups'

function Log  { param($msg) Write-Host "[uninstall] $msg" -ForegroundColor Cyan }

$OwnedFiles = @(
    '.claude/CLAUDE.md'
    '.claude/settings.json'
    '.claude/agents/document-agent.md'
    '.claude/skills/commit/SKILL.md'
    '.codex/AGENTS.md'
    '.codex/config.toml'
    '.codex/agents/critic.toml'
    '.codex/skills/bug-analysis/SKILL.md'
    '.codex/skills/implementation-planner/SKILL.md'
    '.codex/skills/tradeoff-analyzer/SKILL.md'
    '.claude-codex/engineering-standards.md'
)

Log "About to remove these files (only):"
$OwnedFiles | ForEach-Object { Write-Host "  - $HOME/$_" }
$confirm = Read-Host "Continue? [y/N]"
if ($confirm -notmatch '^[Yy]$') { Log "Aborted."; exit 0 }

foreach ($f in $OwnedFiles) {
    $full = Join-Path $HOME $f
    if (Test-Path $full) {
        Remove-Item -Force $full
        Log "  removed $f"
    }
}

if (Test-Path $BackupRoot) {
    $latest = (Get-ChildItem $BackupRoot | Sort-Object LastWriteTime -Descending | Select-Object -First 1).Name
    if ($latest) {
        $restore = Read-Host "Restore previous config from backup $latest? [y/N]"
        if ($restore -match '^[Yy]$') {
            Copy-Item -Recurse -Force "$BackupRoot/$latest/*" $HOME
            Log "Restored from $BackupRoot/$latest"
        }
    }
}

Log "Uninstall complete."
