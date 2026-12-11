param(
 [string]$Godot = "godot",
 [ValidateRange(1,10000)][int]$Players = 20,
 [ValidateRange(1,365)][int]$Days = 20,
 [ValidateSet("Mixed","Casual","Regular","Dedicated","Hardcore","Collector","Strategic")][string]$Profile = "Mixed",
 [int]$Seed = 1000,
 [ValidateRange(1,32)][int]$Workers = 1,
 [ValidateRange(10,86400)][int]$TimeoutSeconds = 1800,
 [string]$Export = "balance_lab"
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$exe = (Get-Command $Godot -CommandType Application).Source
$folder = Join-Path $root $Export
New-Item -ItemType Directory -Force $folder | Out-Null
$profiles = @("Casual","Regular","Dedicated","Hardcore","Collector","Strategic")
$results = @()
$details = @()
$pending = @()
$next = 0
while ($next -lt $Players -or $pending.Count -gt 0) {
 while ($next -lt $Players -and $pending.Count -lt $Workers) {
  $p = if ($Profile -eq "Mixed") { $profiles[$next % 6] } else { $Profile }
  $n = $next + $Seed
  $pending += Start-Job -ArgumentList $exe,$root,$n,$Days,$p,$TimeoutSeconds -ScriptBlock {
   param($exe,$root,$n,$days,$p,$limit)
   $info = New-Object System.Diagnostics.ProcessStartInfo
   $info.FileName = $exe
   $info.WorkingDirectory = $root
   $info.Arguments = "--headless --fixed-fps 30 --disable-render-loop --path . --script res://tools/balance_lab.gd -- $n $days $p"
   $info.UseShellExecute = $false
   $info.RedirectStandardOutput = $true
   $info.RedirectStandardError = $true
   $proc = [System.Diagnostics.Process]::Start($info)
   try {
    $out = $proc.StandardOutput.ReadToEndAsync()
    $err = $proc.StandardError.ReadToEndAsync()
    if (-not $proc.WaitForExit($limit * 1000)) { $proc.Kill(); $proc.WaitForExit(); throw "Timeout seed $n" }
    $stdout = $out.GetAwaiter().GetResult()
    $stderr = $err.GetAwaiter().GetResult()
    $line = ($stdout -split "\r?\n" | Where-Object { $_ -like "LAB_RESULT *" } | Select-Object -Last 1)
    if ($proc.ExitCode -ne 0 -or !$line -or ($stdout + $stderr) -match '(?m)^\s*(SCRIPT ERROR:|ERROR:)') { throw "Seed $n failed: $stderr $stdout" }
    $line.Substring(11)
   } finally { $proc.Dispose() }
  }
  $next++
 }
 $done = Wait-Job -Job $pending -Any
 try {
  $row = Receive-Job $done -ErrorAction Stop | ConvertFrom-Json
  $details += $row
  $row = $row | Select-Object * -ExcludeProperty timeline,phase_stats,skill_counts,builds,actions
  $row.team = $row.team -join "+"
  $row.levels = $row.levels -join "+"
  $results += $row
  $row | Export-Csv (Join-Path $folder "players.csv") -NoTypeInformation -Encoding UTF8 -Append:($results.Count -gt 1)
  Write-Host "$($results.Count)/$Players - $($row.profile) - fase $($row.phase)"
 } finally {
  Remove-Job $done -Force
  $pending = @($pending | Where-Object Id -ne $done.Id)
 }
}
$details | ConvertTo-Json -Depth 15 | Set-Content (Join-Path $folder "players.json") -Encoding UTF8
$summary = $results | Group-Object profile | ForEach-Object {
 [pscustomobject]@{Profile=$_.Name;Players=$_.Count;MeanCompleted=[math]::Round(($_.Group | Measure-Object best_completed -Average).Average,2);MeanDefeats=[math]::Round(($_.Group | Measure-Object defeats -Average).Average,2);MeanPaidChests=[math]::Round(($_.Group | Measure-Object paid_chests -Average).Average,2);MeanTalents=[math]::Round(($_.Group | Measure-Object talents_spent -Average).Average,2);MeanEnhancements=[math]::Round(($_.Group | Measure-Object enhancements -Average).Average,2);MeanReforges=[math]::Round(($_.Group | Measure-Object reforges -Average).Average,2);MeanBondXP=[math]::Round(($_.Group | Measure-Object bond_xp -Average).Average,2)}
}
$summary | Format-Table
$summary | ConvertTo-Html -Title "Beastbound Balance Lab" -PreContent "<h1>Beastbound Balance Lab</h1><p>$Players players / $Days days / seed $Seed</p>" | Set-Content (Join-Path $folder "report.html") -Encoding UTF8
