# Claude Code + Codex Workflow — Project Bootstrap (Windows / PowerShell)
#
# Scaffolds a project with .claude/, .codex/, wiki/, and docs/ layout.
# Runs the wiki vault setup (requires WSL or Git Bash for the bash scripts)
# and prints graphify install instructions.
#
# Usage: powershell project-template/init-project.ps1 [-Target <path>]
#        (defaults to current directory)

param(
    [string]$Target = (Get-Location).Path
)

$ErrorActionPreference = 'Stop'

$Target   = (Resolve-Path $Target).Path
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$Template = Join-Path $RepoRoot 'project-template'

function Log  { param($msg) Write-Host "[init-project] $msg" -ForegroundColor Cyan }
function Warn { param($msg) Write-Host "[init-project] $msg" -ForegroundColor Yellow }
function Err  { param($msg) Write-Host "[init-project] $msg" -ForegroundColor Red }

function Copy-DirSafe {
    param([string]$Src, [string]$Dest)
    if (Test-Path $Dest) {
        $ans = Read-Host "  $Dest already exists. Overwrite? [y/N]"
        if ($ans -notmatch '^[Yy]$') { Log "  skipped $Dest"; return }
    }
    New-Item -ItemType Directory -Force -Path (Split-Path $Dest -Parent) | Out-Null
    Copy-Item -Recurse -Force $Src $Dest
    Log "  created $Dest"
}

Log "Target project: $Target"
Log "Template source: $Template"
Write-Host ""

# 1. Verify target is a git repo
if (-not (Test-Path (Join-Path $Target '.git'))) {
    Warn "$Target is not a git repo. git features (git status, commit skill) will not work."
    $ans = Read-Host "Continue anyway? [y/N]"
    if ($ans -notmatch '^[Yy]$') { Log "Aborted."; exit 0 }
}

# 2. Verify global install ran
if (-not (Test-Path (Join-Path $HOME '.claude-codex/engineering-standards.md'))) {
    Err "Global install not found. Run: powershell $RepoRoot\global\install.ps1 first."
    exit 1
}

# 3-6. Copy template folders
Log "Copying template scaffold into $Target..."
Copy-DirSafe (Join-Path $Template '.claude') (Join-Path $Target '.claude')
Copy-DirSafe (Join-Path $Template '.codex')  (Join-Path $Target '.codex')
Copy-DirSafe (Join-Path $Template 'wiki')    (Join-Path $Target 'wiki')
if (-not (Test-Path (Join-Path $Target 'docs'))) {
    Copy-DirSafe (Join-Path $Template 'docs') (Join-Path $Target 'docs')
} else {
    New-Item -ItemType Directory -Force -Path (Join-Path $Target 'docs/plans')   | Out-Null
    New-Item -ItemType Directory -Force -Path (Join-Path $Target 'docs/reviews') | Out-Null
    Log "  ensured docs/plans and docs/reviews exist (existing docs/ preserved)"
}

# 7. Wiki vault setup (Obsidian config) — requires bash (WSL or Git Bash)
$SetupVault = Join-Path $Target 'wiki/bin/setup-vault.sh'
if (Test-Path $SetupVault) {
    if (Get-Command bash -ErrorAction SilentlyContinue) {
        Log "Running wiki vault Obsidian setup (via bash)..."
        Push-Location (Join-Path $Target 'wiki')
        try { bash bin/setup-vault.sh } catch { Warn "setup-vault.sh failed — run manually: cd $Target/wiki && bash bin/setup-vault.sh" }
        Pop-Location
    } else {
        Warn "bash not found. Install WSL or Git Bash, then run: cd $Target/wiki && bash bin/setup-vault.sh"
    }
}

# 8. (No multi-agent symlink needed — wiki skills now live in .claude/skills/ and .codex/skills/ directly,
#    auto-discovered by each tool from the project's standard skill folders.)

# 9. Graphify
if (Get-Command graphify -ErrorAction SilentlyContinue) {
    Log "Installing graphify skill into this project..."
    Push-Location $Target
    try { graphify install } catch { Warn "graphify install failed — run manually later" }
    Pop-Location
    Log "To enable graphify for Codex as well:  cd $Target; graphify install --platform codex"
} else {
    Warn "graphify not found in PATH. Install with:  pip install graphifyy"
    Warn "Then run from project root:  graphify install  (and optionally: graphify install --platform codex)"
}

# 10. .gitignore entries
$Gitignore = Join-Path $Target '.gitignore'
if (-not (Test-Path $Gitignore)) { New-Item -ItemType File -Path $Gitignore | Out-Null }
$existing = Get-Content $Gitignore -ErrorAction SilentlyContinue
foreach ($entry in @('wiki/.raw/', 'graphify-out/', '.claude/settings.local.json')) {
    if ($existing -notcontains $entry) {
        Add-Content -Path $Gitignore -Value $entry
        Log "  added to .gitignore: $entry"
    }
}

Write-Host ""
Log "Project bootstrap complete."
Write-Host @"

─────────────────────────────────────────────────────────────────────
NEXT STEPS

1. Open the project root in Obsidian:
   Obsidian → Manage Vaults → Open folder as vault → $Target

2. Customize the project stubs:
   - $Target\.claude\CLAUDE.md
   - $Target\.codex\AGENTS.md
   - $Target\.claude\rules\stack.md.example  →  rename to stack.md and adapt

3. Open Claude Code in the project and scaffold the wiki:
   > cd $Target; claude
   Then in Claude, type: /wiki

4. After committing some initial code, build the graphify graph:
   > cd $Target; /graphify .     (inside Claude)

5. Drop sources into $Target\wiki\.raw\ and ingest them:
   Tell Claude: 'ingest [filename]'
─────────────────────────────────────────────────────────────────────
"@
