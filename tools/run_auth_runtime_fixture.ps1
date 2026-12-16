param([string]$Godot = "godot", [int]$TimeoutSeconds = 120, [switch]$LiveSwitch)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$exe = (Get-Command $Godot -CommandType Application -ErrorAction Stop).Source
$token = [Guid]::NewGuid().ToString("N")
$stages = if ($LiveSwitch) { @("live_switch") } else { @("a", "b", "restore_a", "session_a") }
foreach ($stage in $stages) {
    Write-Host "=== Auth fixture $token / $stage ==="
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = $exe
    $info.WorkingDirectory = $root
    $info.Arguments = "--headless --path . res://tests/auth_runtime_fixture.tscn -- --auth-scoped-dev --auth-fixture=$token --fixture-stage=$stage"
    if ($LiveSwitch) {
        $info.Arguments = "--headless --path . res://tests/auth_live_switch_fixture.tscn -- --auth-scoped-dev --auth-live-switch-dev --auth-fixture=$token"
    }
    $info.UseShellExecute = $false
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $info
    try {
        if (-not $process.Start()) { throw "Godot failed to start" }
        $out = $process.StandardOutput.ReadToEndAsync()
        $err = $process.StandardError.ReadToEndAsync()
        $timedOut = -not $process.WaitForExit($TimeoutSeconds * 1000)
        if ($timedOut -and -not $process.HasExited) { $process.Kill() }
        $process.WaitForExit()
        $log = $out.GetAwaiter().GetResult() + "`n" + $err.GetAwaiter().GetResult()
        $logPath = Join-Path ([System.IO.Path]::GetTempPath()) "beastbound-auth-$token-$stage.log"
        [System.IO.File]::WriteAllText($logPath, $log, [System.Text.Encoding]::UTF8)
        Write-Host $log
        Write-Host "Log: $logPath"
        if ($timedOut) { throw "Auth fixture timed out: $stage (see log above)" }
        if ($process.ExitCode -ne 0 -or $log -match '(?m)^\s*(SCRIPT ERROR:|ERROR:|FAIL\s)') {
            throw "Auth fixture failed: $stage"
        }
        if ($LiveSwitch -and $log -notmatch '(?m)^Live account switch A/B/A passed\s*
    } finally {
        $process.Dispose()
    }
}
if ($LiveSwitch) {
    Write-Host "Live account switch A/B/A passed. Fixture retained for diagnosis: $token"
} else {
    Write-Host "Four isolated account runtime stages passed. Fixture retained for diagnosis: $token"
}
) {
            throw "Live switch exited without completing all assertions"
        }
    } finally {
        $process.Dispose()
    }
}
if ($LiveSwitch) {
    Write-Host "Live account switch A/B/A passed. Fixture retained for diagnosis: $token"
} else {
    Write-Host "Four isolated account runtime stages passed. Fixture retained for diagnosis: $token"
}
