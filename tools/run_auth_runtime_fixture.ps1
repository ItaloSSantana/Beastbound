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
        if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
            $process.Kill()
            $process.WaitForExit()
            throw "Auth fixture timed out"
        }
        $log = $out.GetAwaiter().GetResult() + "`n" + $err.GetAwaiter().GetResult()
        Write-Host $log
        if ($process.ExitCode -ne 0 -or $log -match '(?m)^\s*(SCRIPT ERROR:|ERROR:|FAIL\s)') {
            throw "Auth fixture failed: $stage"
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
