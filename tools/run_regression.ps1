param([string]$Godot = "godot", [ValidateRange(10,3600)][int]$TimeoutSeconds = 120, [string]$TestFilter = "test_*.gd")
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$exe = (Get-Command $Godot -CommandType Application -ErrorAction Stop).Source
$regression_user_dir = Join-Path $root ".godot/regression-user"
New-Item -ItemType Directory -Force -Path $regression_user_dir | Out-Null
$user_data_arg = '--user-data-dir="' + $regression_user_dir + '"'

function Invoke-GodotChecked {
    param([string[]]$Arguments, [int]$Limit, [string]$TestName = "")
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
        # Only the deliberate malformed fixtures may emit these exact diagnostics.
        # Keep the full original output visible and require successful assertions/exit code.
        $diagnostics = @([regex]::Matches($stdout + "`n" + $stderr, '(?m)^\s*(?:SCRIPT ERROR:|ERROR:|FAIL\s)[^\r\n]*') | ForEach-Object { $_.Value.Trim() })
        $expected = @()
        if ($TestName -eq "test_idle_progression_persistence.gd") {
            $expected = @("ERROR: ConfigFile parse error at user://stage3_recovery_economy.cfg:0: Unexpected EOF while parsing simple tag.","ERROR: ConfigFile parse error at user://stage3_recovery_economy.cfg:0: Unexpected EOF while parsing simple tag.")
        } elseif ($TestName -eq "test_player_profile.gd") {
            $expected = @("ERROR: ConfigFile parse error at user://profile_corrupt_test.cfg:0: Unexpected EOF while parsing simple tag.","ERROR: Player profile file is unreadable; preserving it and using a read-only session profile.")
        }
        foreach ($message in $expected) {
            $index = [array]::IndexOf($diagnostics, $message)
            if ($index -ge 0) {
                $diagnostics = @(for ($i = 0; $i -lt $diagnostics.Count; $i++) { if ($i -ne $index) { $diagnostics[$i] } })
                Write-Host "Diagnostico esperado de fixture: $message"
            }
        }
        $hasErrors = $diagnostics.Count -gt 0
        Write-Host "ExitCode=$exitCode; Timeout=$timedOut; ErrosNoLog=$hasErrors"
        return (-not $timedOut -and $exitCode -eq 0 -and -not $hasErrors)
    } finally {
        if (-not $process.HasExited) { $process.Kill() }
        $process.Dispose()
    }
}

# Migrate old Balance Lab report directories before editor import.
# Only mark dedicated generated-report directories; do not delete CSVs or other files.
foreach ($dir in (Get-ChildItem -LiteralPath $root -Directory -Filter "balance_lab*")) {
    $marker = Join-Path $dir.FullName ".gdignore"
    if ((Test-Path -LiteralPath $marker) -or !(Test-Path -LiteralPath (Join-Path $dir.FullName "players.csv") -PathType Leaf)) { continue }
    $known = @("players.csv","players.json","report.html","scenario_summary.csv","paired_comparisons.csv","effect_summary.csv")
    $unexpected = @(Get-ChildItem -LiteralPath $dir.FullName -Force | Where-Object { $_.PSIsContainer -or ($_.Name -notin $known -and $_.Name -notlike "*.translation" -and $_.Name -notlike "*.csv.import") })
    if ($unexpected.Count -gt 0) {
        Write-Warning "Skipping automatic Godot exclusion for $($dir.Name): unrelated files present. Move its reports outside the project."
        continue
    }
    New-Item -ItemType File -Path $marker -Force | Out-Null
    Write-Host "Godot import exclusion: $($dir.Name)"
}

if (-not (Invoke-GodotChecked -Arguments @("--headless",$user_data_arg,"--path",".","--editor","--import") -Limit ([Math]::Max(600,$TimeoutSeconds)))) {
    throw "Falha na importacao do projeto (consulte ExitCode e ErrosNoLog acima)"
}
$failed = @()
$tests = @(Get-ChildItem (Join-Path $root "tests") -Filter $TestFilter | Sort-Object Name)
if ($tests.Count -eq 0) { throw "Nenhum teste encontrado para o filtro $TestFilter" }
foreach ($test in $tests) {
    Write-Host "=== $($test.Name) ==="
    if (-not (Invoke-GodotChecked -Arguments @("--headless",$user_data_arg,"--path",".","--script","res://tests/$($test.Name)") -Limit $TimeoutSeconds -TestName $test.Name)) { $failed += $test.Name }
}
Write-Host "Testes: $($tests.Count); falhas: $($failed.Count)"
if ($failed.Count -gt 0) { throw ("Falharam: " + ($failed -join ", ")) }
