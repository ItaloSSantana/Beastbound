param([string]$Godot = "godot")
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Push-Location $root
try {
    & $Godot --headless --path . --editor --import
    if ($LASTEXITCODE -ne 0) { throw "Falha na importação: $LASTEXITCODE" }
    $failed = @()
    $tests = @(Get-ChildItem tests -Filter "test_*.gd" | Sort-Object Name)
    if ($tests.Count -eq 0) { throw "Nenhum teste encontrado" }
    foreach ($test in $tests) {
        Write-Host "=== $($test.Name) ==="
        & $Godot --headless --path . --script "res://tests/$($test.Name)"
        if ($LASTEXITCODE -ne 0) { $failed += $test.Name }
    }
    Write-Host "Testes: $($tests.Count); falhas: $($failed.Count)"
    if ($failed.Count -gt 0) { throw ("Falharam: " + ($failed -join ", ")) }
} finally { Pop-Location }
