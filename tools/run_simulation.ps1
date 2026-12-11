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
 [ValidateRange(0,1440)][int]$Minutes = 0,
 [ValidateSet("On","Off")][string]$Bond = "On",
 [ValidateSet("None","GearTalents","All")][string]$Matrix = "None"
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$exe = (Get-Command $Godot -CommandType Application).Source
# Reports are data, not Godot assets. Keep the importer out of the export directory.
$folder = [System.IO.Path]::GetFullPath((Join-Path $root $Export))
$rootPrefix = [System.IO.Path]::GetFullPath($root).TrimEnd([char]'\', [char]'/') + [System.IO.Path]::DirectorySeparatorChar
if (!$folder.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) { throw "Export must be a dedicated subdirectory of the project." }
if (Test-Path -LiteralPath $folder) {
 $existing = @(Get-ChildItem -LiteralPath $folder -Force)
 $known = @(".gdignore","players.csv","players.json","report.html","scenario_summary.csv","paired_comparisons.csv","effect_summary.csv")
 if (@($existing | Where-Object { $_.PSIsContainer -or ($_.Name -notin $known -and $_.Name -notlike "*.translation" -and $_.Name -notlike "*.csv.import") }).Count -gt 0) {
  throw "Export directory contains unrelated files. Choose a new dedicated export folder."
 }
}
New-Item -ItemType Directory -Force $folder | Out-Null
New-Item -ItemType File -Path (Join-Path $folder ".gdignore") -Force | Out-Null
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
# Each base player has the same seed, team and profile in every scenario.
$scenarios = @()
if ($Matrix -eq "None") {
 $scenarios += [pscustomobject]@{Gear=$Gear;Talents=$Talents;Bond=$Bond}
} else {
 $bondModes = if ($Matrix -eq "All") { @("On","Off") } else { @($Bond) }
 foreach ($b in $bondModes) {
  foreach ($g in @("On","Off")) {
   foreach ($t in @("Auto","None")) { $scenarios += [pscustomobject]@{Gear=$g;Talents=$t;Bond=$b} }
  }
 }
}
if ($Matrix -ne "None" -and ($Gear -ne "On" -or $Talents -ne "Auto")) { throw "Matrix controls Gear and Talents; omit those flags." }
if ($Matrix -eq "All" -and $Bond -ne "On") { throw "All matrix controls Bond; omit that flag." }
$scenarioCount = $scenarios.Count
$totalRuns = $Players * $scenarioCount
Write-Host "$Players base players x $scenarioCount scenarios = $totalRuns runs; max $Workers Godot processes."
$started = Get-Date
$results = @()
$details = @()
$pending = @()
$next = 0
while ($next -lt $totalRuns -or $pending.Count -gt 0) {
 while ($next -lt $totalRuns -and $pending.Count -lt $Workers) {
  $playerIndex = [int][math]::Floor($next / $scenarioCount)
  $scenario = $scenarios[$next % $scenarioCount]
  $p = if ($Profile -eq "Mixed") { $profiles[$playerIndex % 6] } else { $Profile }
  $pair = if ($Team -eq "AllPairs") { $pairs[$playerIndex % 10] } else { $Team }
  $n = if ($Team -eq "AllPairs") { $Seed + [int][math]::Floor($playerIndex / 10) } else { $playerIndex + $Seed }
  $scenarioId = "G{0}_T{1}_B{2}" -f [int]($scenario.Gear -eq "On"),[int]($scenario.Talents -ne "None"),[int]($scenario.Bond -eq "On")
  $pending += Start-Job -ArgumentList $exe,$root,$n,$Days,$p,$TimeoutSeconds,$pair,$scenario.Gear,$scenario.Talents,$Minutes,$scenario.Bond,($playerIndex+1),$scenarioId -ScriptBlock {
   param($exe,$root,$n,$days,$p,$limit,$pair,$gear,$talents,$minutes,$bond,$playerId,$scenarioId)
   $timer = [System.Diagnostics.Stopwatch]::StartNew()
   $info = New-Object System.Diagnostics.ProcessStartInfo
   $info.FileName = $exe
   $info.WorkingDirectory = $root
   $info.Arguments = "--headless --fixed-fps 30 --disable-render-loop --path . --script res://tools/balance_lab.gd -- $n $days $p $pair $gear $talents $minutes $bond"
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
    $record = $line.Substring(11) | ConvertFrom-Json
    $record | Add-Member -NotePropertyName player_id -NotePropertyValue $playerId
    $record | Add-Member -NotePropertyName scenario -NotePropertyValue $scenarioId
    $record | Add-Member -NotePropertyName runtime_seconds -NotePropertyValue ([math]::Round($timer.Elapsed.TotalSeconds,2))
    $record | ConvertTo-Json -Depth 30 -Compress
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
  Write-Host "$($results.Count)/$totalRuns - P$($row.player_id) $($row.scenario) - $($row.team) - fase $($row.phase)"
 } finally {
  Remove-Job $done -Force
  $pending = @($pending | Where-Object Id -ne $done.Id)
 }
}
ConvertTo-Json -InputObject @($details) -Depth 20 | Set-Content (Join-Path $folder "players.json") -Encoding UTF8
$groupKey = if ($Matrix -ne "None") { "scenario" } elseif ($Team -eq "AllPairs") { "team" } else { "profile" }
$summary = $results | Group-Object $groupKey | ForEach-Object {
 [pscustomobject]@{Group=$_.Name;Players=$_.Count;MeanCompleted=[math]::Round(($_.Group | Measure-Object best_completed -Average).Average,2);MeanDefeats=[math]::Round(($_.Group | Measure-Object defeats -Average).Average,2);MeanPaidChests=[math]::Round(($_.Group | Measure-Object paid_chests -Average).Average,2);MeanTalents=[math]::Round(($_.Group | Measure-Object talents_spent -Average).Average,2);MeanEnhancements=[math]::Round(($_.Group | Measure-Object enhancements -Average).Average,2);MeanReforges=[math]::Round(($_.Group | Measure-Object reforges -Average).Average,2);MeanBondXP=[math]::Round(($_.Group | Measure-Object bond_xp -Average).Average,2);MeanEnergyEnd=[math]::Round(($_.Group | Measure-Object energy_end -Average).Average,2);MeanSkippedEnergy=[math]::Round(($_.Group | Measure-Object skipped_energy -Average).Average,2)}
}
$summary | Export-Csv (Join-Path $folder "scenario_summary.csv") -NoTypeInformation -Encoding UTF8
$summary | Format-Table
if ($Matrix -ne "None") {
 # Matched contrasts at each fixed level of the other factors.
 $comparisons = @()
 foreach ($group in ($results | Group-Object player_id)) {
  $byScenario = @{}
  foreach ($row in $group.Group) { $byScenario[$row.scenario] = $row }
  if ($group.Count -ne $scenarioCount -or $byScenario.Count -ne $scenarioCount) { throw "Incomplete matrix for player $($group.Name)" }
  foreach ($row in $group.Group) {
   $id = [string]$row.scenario
   foreach ($factor in @("G","T","B")) {
    if ($id -notmatch "$($factor)1") { continue }
    $other = $id.Replace("$($factor)1","$($factor)0")
    if (!$byScenario.ContainsKey($other)) { continue }
    $off = $byScenario[$other]
    if ($row.team -ne $off.team -or $row.seed -ne $off.seed -or $row.profile -ne $off.profile) { throw "Unmatched matrix inputs." }
    $comparisons += [pscustomobject]@{
     Player=$row.player_id;Team=$row.team;Seed=$row.seed;Factor=$factor;OnScenario=$id;OffScenario=$other
     PhasesOn=$row.best_completed;PhasesOff=$off.best_completed;DeltaPhases=([int]$row.best_completed-[int]$off.best_completed)
     DeltaDefeats=([int]$row.defeats-[int]$off.defeats);DeltaWaves=([int]$row.waves_won-[int]$off.waves_won)
    }
   }
  }
 }
 $comparisons | Export-Csv (Join-Path $folder "paired_comparisons.csv") -NoTypeInformation -Encoding UTF8
 $comparisons | Group-Object OnScenario,OffScenario | ForEach-Object {
  [pscustomobject]@{Contrast=$_.Name;Pairs=$_.Count;MeanDeltaPhases=[math]::Round(($_.Group | Measure-Object DeltaPhases -Average).Average,2);MeanDeltaDefeats=[math]::Round(($_.Group | Measure-Object DeltaDefeats -Average).Average,2)}
 } | Export-Csv (Join-Path $folder "effect_summary.csv") -NoTypeInformation -Encoding UTF8
}
Write-Host ("Wall time: {0:N1}s; runs: {1}; concurrency limit: {2}" -f ((Get-Date)-$started).TotalSeconds,$totalRuns,$Workers)
$summary | ConvertTo-Html -Title "Beastbound Balance Lab" -PreContent "<h1>Beastbound Balance Lab</h1><p>$Players base players / $totalRuns runs / $Days days / seed $Seed / matrix $Matrix</p>" | Set-Content (Join-Path $folder "report.html") -Encoding UTF8
