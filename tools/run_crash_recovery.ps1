param([string]$Godot = "godot", [int]$TimeoutSeconds = 45, [switch]$Extended, [string]$Only = "")
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$exe = (Get-Command $Godot -CommandType Application -ErrorAction Stop).Source
$base = Join-Path ([IO.Path]::GetTempPath()) ("beastbound-crash-" + [Guid]::NewGuid().ToString("N"))
[IO.Directory]::CreateDirectory($base) | Out-Null

function Start-Fixture([string]$Folder, [string]$Script, [string]$Mode, [string]$Stage) {
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $exe
    $info.WorkingDirectory = $root
    $entry = if ($Script -eq "crash_producer_worker") { "res://tests/$Script.tscn" } else { "--script res://tests/$Script.gd" }
    $info.Arguments = "--headless --path . $entry -- $Mode $Stage"
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.EnvironmentVariables["APPDATA"] = Join-Path $Folder "appdata"
    $info.EnvironmentVariables["BEAST_CRASH_MARKER"] = Join-Path $Folder "marker"
    $process = [Diagnostics.Process]::new()
    $process.StartInfo = $info
    if (-not $process.Start()) { throw "Cannot start Godot" }
    return $process
}

function Run-Case([string]$Kind, [string]$Stage) {
    $folder = Join-Path $base "$Kind-$Stage"
    [IO.Directory]::CreateDirectory($folder) | Out-Null
    $marker = Join-Path $folder "marker"
    $script = if ($Kind -eq "journal") { "crash_recovery_worker" } else { "crash_producer_worker" }
    if ($Kind -eq "journal") {
        $seed = Start-Fixture $folder $script "seed" $Stage
        try {
            $output = $seed.StandardOutput.ReadToEndAsync()
            $errors = $seed.StandardError.ReadToEndAsync()
            if (-not $seed.WaitForExit($TimeoutSeconds * 1000)) { $seed.Kill(); throw "Seed timeout" }
            if ($seed.ExitCode -ne 0) { throw "Seed failed: " + $errors.GetAwaiter().GetResult() }
        } finally { $seed.Dispose() }
    }
    if ($Kind -in @("forge", "talent", "offline", "choice")) {
        $seed = Start-Fixture $folder $script "$(if ($Kind -eq "choice") { "victory" } else { $Kind })_seed" $Stage
        try {
            $output = $seed.StandardOutput.ReadToEndAsync()
            $errors = $seed.StandardError.ReadToEndAsync()
            if (-not $seed.WaitForExit($TimeoutSeconds * 1000)) { $seed.Kill(); throw "Seed timeout" }
            if ($seed.ExitCode -ne 0) { throw "Seed failed: " + $errors.GetAwaiter().GetResult() }
        } finally { $seed.Dispose() }
    }
    $mode = if ($Kind -eq "journal") { "crash" } else { "${Kind}_crash" }
    $child = Start-Fixture $folder $script $mode $Stage
    try {
        $stdout = $child.StandardOutput.ReadToEndAsync()
        $stderr = $child.StandardError.ReadToEndAsync()
        $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
        while (-not (Test-Path -LiteralPath $marker) -and -not $child.HasExited -and [DateTime]::UtcNow -lt $deadline) {
            Start-Sleep -Milliseconds 50
        }
        if (-not (Test-Path -LiteralPath $marker)) {
            if (-not $child.HasExited) { $child.Kill() }
            $child.WaitForExit()
            throw "Missing crash marker $Kind/$Stage : $($stdout.GetAwaiter().GetResult()) $($stderr.GetAwaiter().GetResult())"
        }
        $child.Kill()
        $child.WaitForExit()
        [IO.File]::WriteAllText((Join-Path $folder "killed.log"), $stdout.GetAwaiter().GetResult() + "`n" + $stderr.GetAwaiter().GetResult())
    } finally {
        if (-not $child.HasExited) { $child.Kill() }
        $child.Dispose()
    }
    $mode = if ($Kind -eq "journal") { "recover" } else { "${Kind}_verify" }
    $verify = Start-Fixture $folder $script $mode $Stage
    try {
        $stdout = $verify.StandardOutput.ReadToEndAsync()
        $stderr = $verify.StandardError.ReadToEndAsync()
        if (-not $verify.WaitForExit($TimeoutSeconds * 1000)) { $verify.Kill(); throw "Recovery timeout" }
        $log = $stdout.GetAwaiter().GetResult() + "`n" + $stderr.GetAwaiter().GetResult()
        [IO.File]::WriteAllText((Join-Path $folder "recovered.log"), $log)
        if ($verify.ExitCode -ne 0 -or $log -match '(?m)^\s*(SCRIPT ERROR:|FAIL\s)') { throw "Recovery failed $Kind/$Stage : $log" }
        Write-Host "PASS $Kind/$Stage"
    } finally { $verify.Dispose() }
}
if (-not $Only -or $Only -eq "journal") { foreach ($stage in @("before_journal", "prepared", "first_write", "before_commit", "committed")) { Run-Case "journal" $stage } }
foreach ($kind in @("reward", "map")) { if ($Only -and $Only -ne $kind) { continue }
    foreach ($stage in @("before", "inside", "after")) { Run-Case $kind $stage }
}


if ($Extended) {
    foreach ($kind in @("forge", "talent", "bond", "offline", "victory", "choice")) { if ($Only -and $Only -ne $kind) { continue }
        foreach ($stage in @("before", "inside", "after")) { Run-Case $kind $stage }
    }
}
Write-Host "Crash fixtures passed. Logs: $base"
