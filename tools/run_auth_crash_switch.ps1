param([string]$Godot = "godot")
$ErrorActionPreference = "Stop"
$exe = (Get-Command $Godot -CommandType Application).Source
$root = Split-Path -Parent $PSScriptRoot
$token = [Guid]::NewGuid().ToString("N")
$folder = Join-Path ([IO.Path]::GetTempPath()) ("beastbound-auth-crash-" + $token)
[IO.Directory]::CreateDirectory($folder) | Out-Null
function Start-Child([string]$Mode) {
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $exe
    $info.WorkingDirectory = $root
    $info.Arguments = "--headless --path . res://tests/auth_crash_switch.tscn -- --auth-scoped-dev --auth-fixture=$token $Mode"
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.EnvironmentVariables["APPDATA"] = Join-Path $folder "appdata"
    $info.EnvironmentVariables["BEAST_CRASH_MARKER"] = Join-Path $folder "marker"
    $p = [Diagnostics.Process]::new()
    $p.StartInfo = $info
    if (-not $p.Start()) { throw "Godot failed to start" }
    return $p
}
$p = Start-Child "crash"
try {
    $out = $p.StandardOutput.ReadToEndAsync()
    $err = $p.StandardError.ReadToEndAsync()
    $marker = Join-Path $folder "marker"
    $deadline = [DateTime]::UtcNow.AddSeconds(45)
    while (-not (Test-Path -LiteralPath $marker) -and -not $p.HasExited -and [DateTime]::UtcNow -lt $deadline) { Start-Sleep -Milliseconds 50 }
    if (-not (Test-Path -LiteralPath $marker)) {
        if (-not $p.HasExited) { $p.Kill() }
        $p.WaitForExit()
        throw ("Missing marker " + $out.GetAwaiter().GetResult() + $err.GetAwaiter().GetResult())
    }
    $p.Kill()
    $p.WaitForExit()
    [IO.File]::WriteAllText((Join-Path $folder "killed.log"), $out.GetAwaiter().GetResult() + $err.GetAwaiter().GetResult())
} finally {
    if (-not $p.HasExited) { $p.Kill() }
    $p.Dispose()
}
$p = Start-Child "verify"
try {
    $out = $p.StandardOutput.ReadToEndAsync()
    $err = $p.StandardError.ReadToEndAsync()
    if (-not $p.WaitForExit(45000)) { $p.Kill(); throw "Recovery timed out" }
    $log = $out.GetAwaiter().GetResult() + "`n" + $err.GetAwaiter().GetResult()
    [IO.File]::WriteAllText((Join-Path $folder "recovered.log"), $log)
    if ($p.ExitCode -ne 0 -or $log -notmatch "PASS account crash recovery A/B/A" -or $log -match "(?m)^SCRIPT ERROR:") { throw "Recovery failed: $log" }
    Write-Host "PASS account crash recovery A/B/A; logs: $folder"
} finally { $p.Dispose() }
