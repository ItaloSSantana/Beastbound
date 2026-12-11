param(
 [string]$Godot = "godot",
 [ValidateRange(1,10000)][int]$Players = 20,
 [ValidateRange(1,365)][int]$Days = 20,
 [ValidateSet("Mixed","Casual","Regular","Dedicated","Hardcore","Collector","Strategic")][string]$Profile = "Mixed",
 [int]$Seed = 1000,
 [ValidateRange(1,32)][int]$Workers = 1,
 [ValidateRange(10,86400)][int]$TimeoutSeconds = 1800,
 [string]$Export = "balance_lab",
 [ValidatePattern("^(Random|AllPairs|(tigran|fyra|luma|brutus|niko)\+(tigran|fyra|luma|brutus|niko))$")][string]$Team = "Random",
 [ValidateSet("On","Off")][string]$Gear = "On",
 [ValidateSet("Auto","None","Offense","Defense","Utility")][string]$Talents = "Auto",
 [ValidateRange(0,1440)][int]$Minutes = 0
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$exe = (Get-Command $Godot -CommandType Application).Source
$folder = Join-Path $root $Export
New-Item -ItemType Directory -Force $folder | Out-Null
$profiles = @("Casual","Regular","Dedicated","Hardcore","Collector","Strategic")
$heroes = @("tigran","fyra","luma","brutus","niko")
$pairs = @()
for ($i = 0; $i -lt $heroes.Count; $i++) {
 for ($j = $i + 1; $j -lt $heroes.Count; $j++) { $pairs += "$($heroes[$i])+$($heroes[$j])" }
}
if ($Team -eq "AllPairs" -and ($Profile -eq "Mixed" -or $Players % 10 -ne 0)) { throw "AllPairs requires one Profile and Players divisible by 10." }
if ($Team -notin @("Random","AllPairs")) {
 $ids = $Team -split "\+"
 if ($ids[0] -eq $ids[1]) { throw "Team must contain two distinct heroes." }
}
$results = @()
$details = @()
$pending = @()
$next = 0
while ($next -lt $Players -or $pending.Count -gt 0) {
 while ($next -lt $Players -and $pending.Count -lt $Workers) {
  $p = if ($Profile -eq "Mixed") { $profiles[$next % 6] } else { $Profile }
  $pair = if ($Team -eq "AllPairs") { $pairs[$next % 10] } else { $Team }
  $n = if ($Team -eq "AllPairs") { $Seed + [int][math]::Floor($next / 10) } else { $next + $Seed }
  $pending += Start-Job -ArgumentList $exe,$root,$n,$Days,$p,$TimeoutSeconds,$pair,$Gear,$Talents,$Minutes -ScriptBlock {
   param($exe,$root,$n,$days,$p,$limit,$pair,$gear,$talents,$minutes)
   $info = New-Object System.Diagnostics.ProcessStartInfo
   $info.FileName = $exe
   $info.WorkingDirectory = $root
   $info.Arguments = "--headless --fixed-fps 30 --disable-render-loop --path . --script res://tools/balance_lab.gd -- $n $days $p $pair $gear $talents $minutes"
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
    if ($proc.ExitCode -ne 0 -or !$line -or ($stdout + $stderr) -match '(?m)^\s*(SCRIPT ERROR:|ERROR:)') { throw "Seed $n ($pair) failed: $stderr $stdout" }
    $line.Substring(11)
   } finally { $proc.Dispose() }
  }
  $next++
 }
 $done = Wait-Job -Job $pending -Any
 try {
  $row = Receive-Job $done -ErrorAction Stop | ConvertFrom-Json
  $details += $row
  $row = $row | Select-Object * -ExcludeProperty timeline,phase_stats,skill_counts,builds,actions,defeat_details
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
ConvertTo-Json -InputObject @($details) -Depth 20 | Set-Content (Join-Path $folder "players.json") -Encoding UTF8
$groupKey = if ($Team -eq "AllPairs") { "team" } else { "profile" }
$summary = $results | Group-Object $groupKey | ForEach-Object {
 [pscustomobject]@{Group=$_.Name;Players=$_.Count;MeanCompleted=[math]::Round(($_.Group | Measure-Object best_completed -Average).Average,2);MeanDefeats=[math]::Round(($_.Group | Measure-Object defeats -Average).Average,2);MeanPaidChests=[math]::Round(($_.Group | Measure-Object paid_chests -Average).Average,2);MeanTalents=[math]::Round(($_.Group | Measure-Object talents_spent -Average).Average,2);MeanEnhancements=[math]::Round(($_.Group | Measure-Object enhancements -Average).Average,2);MeanReforges=[math]::Round(($_.Group | Measure-Object reforges -Average).Average,2);MeanBondXP=[math]::Round(($_.Group | Measure-Object bond_xp -Average).Average,2);MeanEnergyEnd=[math]::Round(($_.Group | Measure-Object energy_end -Average).Average,2);MeanSkippedEnergy=[math]::Round(($_.Group | Measure-Object skipped_energy -Average).Average,2)}
}
$summary | Format-Table
$summary | ConvertTo-Html -Title "Beastbound Balance Lab" -PreContent "<h1>Beastbound Balance Lab</h1><p>$Players players / $Days days / seed $Seed</p>" | Set-Content (Join-Path $folder "report.html") -Encoding UTF8
