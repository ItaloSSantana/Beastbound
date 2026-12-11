param([string]$Godot = "godot", [ValidateRange(10,3600)][int]$TimeoutSeconds = 120, [string]$TestFilter = "test_*.gd")
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$exe = (Get-Command $Godot -CommandType Application -ErrorAction Stop).Source

function Invoke-GodotChecked {
    param([string[]]$Arguments, [int]$Limit)
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = $exe
    $info.Arguments = $Arguments -join ' '
    $info.WorkingDirectory = $root
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $info.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $info
    try {
        if (-not $process.Start()) { throw "Nao foi possivel iniciar Godot" }
        $outTask = $process.StandardOutput.ReadToEndAsync()
        $errTask = $process.StandardError.ReadToEndAsync()
        $timedOut = -not $process.WaitForExit($Limit * 1000)
        if ($timedOut) {
            if (-not $process.HasExited) { $process.Kill() }
            $process.WaitForExit()
            Write-Host "TIMEOUT: processo interrompido apos $Limit segundos"
        }
        $process.WaitForExit()
        $exitCode = $process.ExitCode
        $stdout = $outTask.GetAwaiter().GetResult()
        $stderr = $errTask.GetAwaiter().GetResult()
        if ($stdout) { Write-Host $stdout }
        if ($stderr) { Write-Host $stderr }
        $hasErrors = ($stdout + $stderr) -match '(?m)^\s*(SCRIPT ERROR:|ERROR:|FAIL\s)'
        Write-Host "ExitCode=$exitCode; Timeout=$timedOut; ErrosNoLog=$hasErrors"
        return (-not $timedOut -and $exitCode -eq 0 -and -not $hasErrors)
    } finally {
        if (-not $process.HasExited) { $process.Kill() }
        $process.Dispose()
    }
}

if (-not (Invoke-GodotChecked -Arguments @("--headless","--path",".","--editor","--import") -Limit ([Math]::Max(600,$TimeoutSeconds)))) {
    throw "Falha na importacao do projeto (consulte ExitCode e ErrosNoLog acima)"
}
$failed = @()
$tests = @(Get-ChildItem (Join-Path $root "tests") -Filter $TestFilter | Sort-Object Name)
if ($tests.Count -eq 0) { throw "Nenhum teste encontrado para o filtro $TestFilter" }
foreach ($test in $tests) {
    Write-Host "=== $($test.Name) ==="
    if (-not (Invoke-GodotChecked -Arguments @("--headless","--path",".","--script","res://tests/$($test.Name)") -Limit $TimeoutSeconds)) { $failed += $test.Name }
}
Write-Host "Testes: $($tests.Count); falhas: $($failed.Count)"
if ($failed.Count -gt 0) { throw ("Falharam: " + ($failed -join ", ")) }
