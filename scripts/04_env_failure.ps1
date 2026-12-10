# 04_env_failure.ps1
# Creates branch env-failure where requirements.txt pins a pytest version that
# does not exist, pushes it (CI fails at pip install), then switches back to main.
#   powershell -ExecutionPolicy Bypass -File scripts\04_env_failure.ps1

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

Write-Step "Creating branch env-failure from main"
Invoke-Native git checkout -b env-failure
try {
    Write-Step "Pinning a non-existent pytest version in requirements.txt"
    [System.IO.File]::WriteAllText((Join-Path (Get-Location) "requirements.txt"), "pytest==99.0.0`n", (New-Object System.Text.UTF8Encoding($false)))
    Invoke-Native git add -A
    Invoke-Native git commit -m "build: bump pytest"
    Write-Step "Pushing env-failure to origin"
    Invoke-Native git push -u origin env-failure
} finally {
    Write-Step "Switching back to main"
    Invoke-Native git checkout main
}
Write-Step "Done. Expect CI on env-failure to fail during 'pip install -r requirements.txt'."
