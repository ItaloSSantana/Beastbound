param([string]$Godot = "godot", [ValidateRange(10,3600)][int]$TimeoutSeconds = 120)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$exe = (Get-Command $Godot -CommandType Application -ErrorAction Stop).Source

function Invoke-GodotChecked {
    param([string[]]$Arguments, [int]$Limit)
    $out = [IO.Path]::GetTempFileName()
    $err = [IO.Path]::GetTempFileName()
    try {
        $process = Start-Process -FilePath $exe -ArgumentList $Arguments -WorkingDirectory $root -NoNewWindow -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
        $timedOut = -not $process.WaitForExit($Limit * 1000)
        if ($timedOut) {
            Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue
            $process.WaitForExit()
            Write-Host "TIMEOUT: processo interrompido apos $Limit segundos"
        }
        $stdout = Get-Content $out -Raw
        $stderr = Get-Content $err -Raw
        if ($stdout) { Write-Host $stdout }
        if ($stderr) { Write-Host $stderr }
        $hasErrors = ($stdout + $stderr) -match '(?m)^\s*(SCRIPT ERROR:|ERROR:|FAIL\s)'
        return (-not $timedOut -and $process.ExitCode -eq 0 -and -not $hasErrors)
    } finally {
        Remove-Item $out,$err -Force -ErrorAction SilentlyContinue
    }
}

if (-not (Invoke-GodotChecked -Arguments @("--headless","--path",".","--editor","--import") -Limit ([Math]::Max(600,$TimeoutSeconds)))) {
    throw "Falha na importacao do projeto"
}
$failed = @()
$tests = @(Get-ChildItem (Join-Path $root "tests") -Filter "test_*.gd" | Sort-Object Name)
if ($tests.Count -eq 0) { throw "Nenhum teste encontrado" }
foreach ($test in $tests) {
    Write-Host "=== $($test.Name) ==="
    if (-not (Invoke-GodotChecked -Arguments @("--headless","--path",".","--script","res://tests/$($test.Name)") -Limit $TimeoutSeconds)) { $failed += $test.Name }
}
Write-Host "Testes: $($tests.Count); falhas: $($failed.Count)"
if ($failed.Count -gt 0) { throw ("Falharam: " + ($failed -join ", ")) }
