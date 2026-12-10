# reset_demo.ps1
# Resets the demo: closes open PRs (if gh is available), deletes remote ci-fix/*
# branches, and reverts the regression commit on main (git revert + push).
#   powershell -ExecutionPolicy Bypass -File scripts\reset_demo.ps1

$ErrorActionPreference = "Stop"

# Run a native command; stop the script if it exits non-zero.
# (ErrorActionPreference does not catch native exit codes in Windows PowerShell.)
function Invoke-Native {
    $exe, $rest = $args
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try { & $exe @rest } finally { $ErrorActionPreference = $prev }
    if ($LASTEXITCODE -ne 0) { throw "Command failed (exit $LASTEXITCODE): $exe $($rest -join " ")" }
}

function Write-Step($msg) { Write-Host "==> $msg" -ForegroundColor Cyan }

# Replace text in a file (UTF-8, no BOM). Fails if the expected text is not there.
function Edit-RepoFile($path, $old, $new) {
    $full = Join-Path (Get-Location) $path
    $text = [System.IO.File]::ReadAllText($full)
    if (-not $text.Contains($old)) { throw "Expected text not found in ${path}: $old" }
    [System.IO.File]::WriteAllText($full, $text.Replace($old, $new), (New-Object System.Text.UTF8Encoding($false)))
}

function Add-RepoText($path, $text) {
    $full = Join-Path (Get-Location) $path
    [System.IO.File]::AppendAllText($full, $text, (New-Object System.Text.UTF8Encoding($false)))
}

function Assert-CleanMain {
    $branch = (Invoke-Native git rev-parse --abbrev-ref HEAD).Trim()
    if ($branch -ne "main") { throw "Must be on main (currently on $branch)." }
    if (Invoke-Native git status --porcelain) { throw "Working tree is not clean. Commit or stash first." }
}

function Test-GhReady {
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { return $false }
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try { gh auth status *> $null } finally { $ErrorActionPreference = $prev }
    return ($LASTEXITCODE -eq 0)
}

Set-Location (Split-Path $PSScriptRoot -Parent)

Assert-CleanMain

# 1) Close open PRs (needs gh).
if (Test-GhReady) {
    Write-Step "Closing open pull requests"
    $prs = Invoke-Native gh pr list --state open --json number --jq ".[].number"
    if (-not $prs) { Write-Step "No open pull requests" }
    foreach ($pr in $prs) {
        Write-Step "Closing PR #$pr"
        Invoke-Native gh pr close $pr
    }
} else {
    Write-Step "gh CLI not available or not logged in: skipping PR cleanup (close PRs manually if needed)"
}

# 2) Delete remote ci-fix/* branches (plain git, works with or without gh).
Write-Step "Looking for remote ci-fix/* branches"
$refs = Invoke-Native git ls-remote --heads origin "refs/heads/ci-fix/*"
$branches = @($refs | Where-Object { $_ } | ForEach-Object { ($_ -split "\s+")[1] -replace "^refs/heads/", "" })
if ($branches.Count -eq 0) { Write-Step "No ci-fix/* branches on origin" }
foreach ($b in $branches) {
    Write-Step "Deleting remote branch $b"
    Invoke-Native git push origin --delete $b
}
Invoke-Native git fetch --prune origin

# 3) Revert the regression commit on main, if it is still in effect.
$regressed = 'return (amount * rate).quantize(Decimal("0.01"))'
$pricing = [System.IO.File]::ReadAllText((Join-Path (Get-Location) "shop/pricing.py"))
if (-not $pricing.Contains($regressed)) {
    Write-Step "calculate_tax already uses ROUND_HALF_UP: nothing to revert"
} else {
    $sha = Invoke-Native git log -n 1 --format=%H --grep="^refactor: simplify tax rounding in calculate_tax"
    if (-not $sha) { throw "Regression is present but its commit was not found in git log." }
    Write-Step "Reverting regression commit $sha"
    Invoke-Native git revert --no-edit $sha
    Write-Step "Pushing the revert to origin/main"
    Invoke-Native git push -u origin main
}
Write-Step "Demo reset complete."
