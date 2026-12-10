# 01_green_history.ps1
# Makes 6 small harmless commits on main and pushes after EACH one (30 s apart),
# so every commit gets its own green CI run. Run from anywhere:
#   powershell -ExecutionPolicy Bypass -File scripts\01_green_history.ps1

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

$changes = @(
    @{ Msg = "docs: clarify subtotal docstring"; Do = {
        Edit-RepoFile "shop/pricing.py" '"""Return the sum of price * qty for all items.' '"""Return the order subtotal: the sum of price * qty over all items.' } },
    @{ Msg = "test: cover shipping just below the free threshold"; Do = {
        Add-RepoText "tests/test_shipping.py" "`n`ndef test_flat_fee_just_below_threshold():`n    assert shipping_cost(Decimal(`"499.99`")) == FLAT_FEE`n" } },
    @{ Msg = "docs: add test command to README"; Do = {
        Add-RepoText "README.md" "`nRun the tests locally with ``pytest -rA -v``.`n" } },
    @{ Msg = "docs: describe Cart storage in docstring"; Do = {
        Edit-RepoFile "shop/cart.py" '"""A shopping cart holding items by name."""' '"""A shopping cart holding (price, qty) entries keyed by item name."""' } },
    @{ Msg = "docs: mention free shipping rule in shipping_cost docstring"; Do = {
        Edit-RepoFile "shop/shipping.py" '"""Return the shipping cost for an order total."""' '"""Return the shipping cost for an order total (free at or above the threshold)."""' } },
    @{ Msg = "docs: tidy notifications module docstring"; Do = {
        Edit-RepoFile "shop/notifications.py" '"""Order notifications sent through a (simulated) message queue."""' '"""Order notifications, sent through a simulated message queue."""' } }
)

for ($i = 0; $i -lt $changes.Count; $i++) {
    $c = $changes[$i]
    Write-Step "Commit $($i + 1)/$($changes.Count): $($c.Msg)"
    & $c.Do
    Invoke-Native git add -A
    Invoke-Native git commit -m $c.Msg
    Write-Step "Pushing commit $($i + 1) to origin/main"
    Invoke-Native git push -u origin main
    if ($i -lt $changes.Count - 1) {
        Write-Step "Waiting 30 s so this commit gets its own CI run"
        Start-Sleep -Seconds 30
    }
}
Write-Step "Done: 6 commits pushed, one CI run each."
