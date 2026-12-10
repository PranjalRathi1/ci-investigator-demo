# 03_regression.ps1
# Creates THREE commits locally and pushes them in ONE push (one CI run):
#   1) README tweak
#   2) "cleanup refactor" of calculate_tax that drops ROUND_HALF_UP (the regression)
#   3) harmless shipping.py docstring change
#   powershell -ExecutionPolicy Bypass -File scripts\03_regression.ps1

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

Write-Step "Commit 1/3: README tweak"
Add-RepoText "README.md" "`nPricing rules (discounts, tax rounding) live in ``shop/pricing.py``.`n"
Invoke-Native git add -A
Invoke-Native git commit -m "docs: point README at pricing rules"

Write-Step "Commit 2/3: refactor calculate_tax rounding (this is the regression)"
Edit-RepoFile "shop/pricing.py" `
    'return (amount * rate).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)' `
    'return (amount * rate).quantize(Decimal("0.01"))'
Invoke-Native git add -A
Invoke-Native git commit -m "refactor: simplify tax rounding in calculate_tax" -m "Quantize directly to cents instead of passing an explicit rounding mode."

Write-Step "Commit 3/3: shipping.py docstring tweak"
# Toggle between two wordings so this script still works after reset_demo.ps1.
$a = '"""Shipping cost rules for the shop."""'
$b = '"""Shipping cost rules for shop orders."""'
if ([System.IO.File]::ReadAllText((Join-Path (Get-Location) "shop/shipping.py")).Contains($a)) {
    Edit-RepoFile "shop/shipping.py" $a $b
} else {
    Edit-RepoFile "shop/shipping.py" $b $a
}
Invoke-Native git add -A
Invoke-Native git commit -m "docs: reword shipping module docstring"

Write-Step "Pushing all 3 commits in one push (one CI run)"
Invoke-Native git push -u origin main
Write-Step "Done. Expect CI to fail in tests/test_cart.py::test_total_with_tax_on_half_cent_boundary."
