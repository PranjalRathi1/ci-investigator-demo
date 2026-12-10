# 02_flaky_runs.ps1
# Triggers 8 extra CI runs on main so the intentionally flaky notifications test
# builds up a pass/fail history. Uses `gh workflow run` if gh is installed and
# logged in; otherwise falls back to empty commits + push.
#   powershell -ExecutionPolicy Bypass -File scripts\02_flaky_runs.ps1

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

$runs = 8
$useGh = Test-GhReady
if ($useGh) { Write-Step "gh CLI found and authenticated: using workflow_dispatch" }
else {
    Write-Step "gh CLI not available or not logged in: falling back to empty commits + push"
    Assert-CleanMain
}

for ($i = 1; $i -le $runs; $i++) {
    if ($useGh) {
        Write-Step "Triggering CI run $i/$runs (gh workflow run ci.yml --ref main)"
        Invoke-Native gh workflow run ci.yml --ref main
    } else {
        Write-Step "Triggering CI run $i/$runs (empty commit + push)"
        Invoke-Native git commit --allow-empty -m "chore: re-run CI ($i/$runs)"
        Invoke-Native git push -u origin main
    }
    if ($i -lt $runs) {
        Write-Step "Waiting 20 s"
        Start-Sleep -Seconds 20
    }
}
Write-Step "Done: $runs CI runs triggered on main."
