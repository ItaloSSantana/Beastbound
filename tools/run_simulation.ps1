param(
 [string]$Godot = "godot",
 [ValidateRange(1,10000)][int]$Players = 20,
 [ValidateRange(1,365)][int]$Days = 20,
 [ValidateSet("Mixed","Casual","Regular","Dedicated","Hardcore","Collector","Strategic")][string]$Profile = "Mixed",
 [int]$Seed = 1000,
 [ValidateRange(0,32)][int]$Workers = 0,
 [ValidateRange(10,86400)][int]$TimeoutSeconds = 1800,
 [string]$Export = "balance_lab",
 [ValidatePattern("^(Random|AllPairs|(tigran|fyra|luma|brutus|niko)\+(tigran|fyra|luma|brutus|niko))$")][string]$Team = "Random",
 [ValidateSet("On","Off")][string]$Gear = "On",
 [ValidateSet("Auto","None","Offense","Defense","Utility")][string]$Talents = "Auto",
 [ValidateRange(0,1440)][int]$Minutes = 0,
 [ValidateSet("On","Off")][string]$Bond = "On",
 [ValidateSet("None","GearTalents","All")][string]$Matrix = "None",
 [switch]$ReferencePolling,
 [switch]$CampaignClear,
 [ValidateSet("Off","Adaptive")][string]$Farm = "Off",
 [switch]$ReferenceAttributes,
 [switch]$LongestFirst,
 [ValidateSet("Balanced","Manual")][string]$ResourceMode = "Balanced",
 [ValidateRange(0,32)][int]$InitialWorkers = 0,
 [ValidateRange(40,99)][int]$CpuTarget = 85,
 [ValidateRange(512,32768)][int]$MinFreeRamMB = 4096,
 [switch]$Checkpoint,
 [switch]$Resume,
 [switch]$ReferenceTicks,
 [switch]$ProfileEngine,
 [ValidateSet("Native","Virtual","Fast")][string]$ClockMode = "Native",
 [switch]$ClockTrace
)
$ErrorActionPreference = "Stop"
$checkpointEnabled = $Checkpoint -or $Resume
if ($ClockTrace -and ($Players -ne 1 -or $Days -ne 1 -or $Minutes -lt 1 -or $Minutes -gt 120 -or $Matrix -ne "None" -or $checkpointEnabled -or $ProfileEngine)) { throw "ClockTrace requires one player, one day, 1-120 explicit minutes, no matrix, profiling or checkpoints." }
$traceMode = if ($ClockTrace) { "Trace" } else { "Off" }
$root = Split-Path -Parent $PSScriptRoot
$exe = (Get-Command $Godot -CommandType Application).Source
. (Join-Path $PSScriptRoot "simulation_resources.ps1")
$resource = New-SimulationResourceState -Mode $ResourceMode -RequestedWorkers $Workers -InitialWorkers $InitialWorkers -CpuTarget $CpuTarget -MinFreeRamMB $MinFreeRamMB
$Workers = $resource.MaxWorkers
# Reports are data, not Godot assets. Keep the importer out of the export directory.
$folder = [System.IO.Path]::GetFullPath((Join-Path $root $Export))
$rootPrefix = [System.IO.Path]::GetFullPath($root).TrimEnd([char]'\', [char]'/') + [System.IO.Path]::DirectorySeparatorChar
if (!$folder.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) { throw "Export must be a dedicated subdirectory of the project." }
if (Test-Path -LiteralPath $folder) {
 $existing = @(Get-ChildItem -LiteralPath $folder -Force)
 $known = @(".gdignore","players.csv","players.json","report.html","scenario_summary.csv","paired_comparisons.csv","effect_summary.csv","resource_usage.csv","benchmark_summary.csv")
 if ($checkpointEnabled) { $known += @("checkpoint_manifest.json","checkpoint_manifest.json.tmp","checkpoint.lock","players.json.tmp","engine_profile.csv") } else { $known += "engine_profile.csv" }
 if (@($existing | Where-Object { $_.PSIsContainer -or ($_.Name -notin $known -and $_.Name -notlike "*.translation" -and $_.Name -notlike "*.csv.import" -and !($checkpointEnabled -and $_.Name -match "^run_[0-9]{6}\.json(\.tmp)?$")) }).Count -gt 0) {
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
if ($Team -eq "AllPairs" -and $Players -lt 10) { throw "AllPairs requires at least ten base players." }
$allProfilesAndPairs = $Team -eq "AllPairs" -and $Profile -eq "Mixed"
if ($allProfilesAndPairs -and $Players % 60 -ne 0) { throw "Mixed AllPairs requires Players divisible by 60 (six profiles x ten pairs per seed)." }
$runMode = if ($CampaignClear) { "CampaignClear" } else { "FixedDuration" }
$attributeMode = if ($ReferenceAttributes) { "Reference" } else { "Cached" }
$tickMode = if ($ReferenceTicks) { "Reference" } else { "Optimized" }
$profileMode = if ($ProfileEngine) { "Profile" } else { "Off" }
# Preserve existing complete seed blocks. For an incomplete last block, select
# a five-edge cycle first (each hero appears twice), then its complementary cycle.
$partialOrder = @(0,4,7,9,3,1,2,5,6,8)
$fullPairPlayers = $Players - ($Players % 10)
if ($Team -eq "AllPairs" -and $Players % 10 -ne 0) {
 Write-Host "AllPairs: $([math]::Floor($Players / 10)) complete seed blocks and $($Players % 10) pairs in the final seed. Pair samples are not equal; use equal-pair weighting for global comparisons."
}
$pollingMode = if ($ReferencePolling) { "Reference" } else { "Optimized" }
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
Write-Host "Resource mode: $ResourceMode; physical cores: $($resource.PhysicalCores); logical CPUs: $($resource.LogicalCores); initial limit: $($resource.CurrentLimit); CPU soft target: $CpuTarget%; free RAM reserve: $MinFreeRamMB MB"
$started = Get-Date
# Direct process scheduler: no extra PowerShell job per simulation.
# Godot stays isolated per run, with exactly the same arguments and tick rate.
$results = New-Object 'System.Collections.Generic.List[object]'
$pending = New-Object 'System.Collections.Generic.List[object]'
$next = 0
# Reorder only launch order, never player IDs, seeds, pairs or scenarios.
$runOrder = @(0..($totalRuns - 1))
if ($LongestFirst -and $Profile -eq "Mixed" -and $Minutes -eq 0) {
 $dailyMinutes = @(20,60,180,480,60,120)
 $runOrder = @($runOrder | Sort-Object -Property @{Expression={
  $pi = [int][math]::Floor($_ / $scenarioCount)
  $profileIndex = if ($allProfilesAndPairs) { [int][math]::Floor(($pi % 60) / 10) } else { $pi % 6 }
  $dailyMinutes[$profileIndex]
 };Descending=$true}, @{Expression={$_};Descending=$false})
}
$jsonPath = Join-Path $folder "players.json"
$jsonTemp = Join-Path $folder "players.json.tmp"
$writer = $null
$finished = $false
$lock = $null
$ownsOutput = $false
$reused = 0
. (Join-Path $PSScriptRoot "simulation_checkpoint.ps1")
try {
try {
 if ($checkpointEnabled) {
  $lock = [System.IO.File]::Open((Join-Path $folder "checkpoint.lock"),[System.IO.FileMode]::OpenOrCreate,[System.IO.FileAccess]::ReadWrite,[System.IO.FileShare]::None)
  $settings = [ordered]@{Players=$Players;Days=$Days;Profile=$Profile;Seed=$Seed;Team=$Team;Gear=$Gear;Talents=$Talents;Bond=$Bond;Matrix=$Matrix;Minutes=$Minutes;RunMode=$runMode;Farm=$Farm;Polling=$pollingMode;Attributes=$attributeMode;Ticks=$tickMode;Profiling=$profileMode;Clock=$ClockMode}
  Initialize-LabCheckpoint -Folder $folder -ProjectRoot $root -GodotExe $exe -Settings $settings -Resume:$Resume
 }
 $ownsOutput = $true
 $writer = New-Object System.IO.StreamWriter($jsonTemp, $false, (New-Object System.Text.UTF8Encoding($false)))
 $writer.WriteLine("[")
 while ($next -lt $totalRuns -or $pending.Count -gt 0) {
  Update-SimulationResources -State $resource -Running $pending.Count
  while ($next -lt $totalRuns -and $pending.Count -lt $resource.CurrentLimit) {
   $runIndex = $runOrder[$next]
   $playerIndex = [int][math]::Floor($runIndex / $scenarioCount)
   $scenario = $scenarios[$runIndex % $scenarioCount]
   $p = if ($allProfilesAndPairs) { $profiles[[int][math]::Floor(($playerIndex % 60) / 10)] } elseif ($Profile -eq "Mixed") { $profiles[$playerIndex % 6] } else { $Profile }
   $pair = if ($Team -eq "AllPairs") {
    $pairIndex = $playerIndex % 10
    if ($playerIndex -ge $fullPairPlayers) { $pairIndex = $partialOrder[$pairIndex] }
    $pairs[$pairIndex]
   } else { $Team }
   $n = if ($allProfilesAndPairs) { $Seed + [int][math]::Floor($playerIndex / 60) } elseif ($Team -eq "AllPairs") { $Seed + [int][math]::Floor($playerIndex / 10) } else { $playerIndex + $Seed }
   $scenarioId = "G{0}_T{1}_B{2}" -f [int]($scenario.Gear -eq "On"),[int]($scenario.Talents -ne "None"),[int]($scenario.Bond -eq "On")
   $checkpointPath = Join-Path $folder ("run_{0:D6}.json" -f $runIndex)
   if ($Resume -and (Test-Path -LiteralPath $checkpointPath)) {
    $saved = Get-Content -LiteralPath $checkpointPath -Raw -Encoding UTF8
    $record = $saved | ConvertFrom-Json
    if ($record.schema -ne 7 -or $record.player_id -ne ($playerIndex+1) -or $record.scenario -ne $scenarioId -or $record.seed -ne $n -or $record.profile -ne $p -or ($pair -ne "Random" -and ($record.team -join "+") -ne $pair) -or $record.days -ne $Days -or $record.run_mode -ne $runMode -or $record.farm_mode -ne $Farm -or $record.attribute_mode -ne $attributeMode -or $record.tick_mode -ne $tickMode -or $record.clock_mode -ne $ClockMode) { throw "Checkpoint identity mismatch: $checkpointPath" }
    Add-LabResult -Record $record -Raw $saved -Writer $writer -Results $results -Folder $folder
    $reused++
    $next++
    Write-Host "$($results.Count)/$totalRuns - restored P$($record.player_id) $scenarioId"
    continue
   }
   if (!(Test-SimulationLaunch -State $resource -Running $pending.Count)) { break }
   $info = New-Object System.Diagnostics.ProcessStartInfo
   $info.FileName = $exe
   $info.WorkingDirectory = $root
   $info.Arguments = "--headless --fixed-fps 30 --disable-render-loop --path . --script res://tools/balance_lab.gd -- $n $Days $p $pair $($scenario.Gear) $($scenario.Talents) $Minutes $($scenario.Bond) $pollingMode $runMode $Farm $attributeMode $tickMode $profileMode $ClockMode $traceMode"
   $info.UseShellExecute = $false
   $info.CreateNoWindow = $true
   $info.RedirectStandardOutput = $true
   $info.RedirectStandardError = $true
   $info.StandardOutputEncoding = [System.Text.Encoding]::UTF8
   $info.StandardErrorEncoding = [System.Text.Encoding]::UTF8
   $timer = [System.Diagnostics.Stopwatch]::StartNew()
   $proc = [System.Diagnostics.Process]::Start($info)
   # Register immediately so the finally block can stop any process if setup fails.
   $job = [pscustomobject]@{Process=$proc;Out=$null;Err=$null;Timer=$timer;Seed=$n;Pair=$pair;PlayerId=($playerIndex+1);Scenario=$scenarioId;CheckpointPath=$checkpointPath}
   $pending.Add($job)
   if ($ResourceMode -eq "Balanced") {
    try { if (!$proc.HasExited) { $proc.PriorityClass = [System.Diagnostics.ProcessPriorityClass]::BelowNormal } } catch { Write-Warning "Could not lower worker priority: $_" }
   }
   $resource.PeakWorkers = [math]::Max($resource.PeakWorkers,$pending.Count)
   $job.Out = $proc.StandardOutput.ReadToEndAsync()
   $job.Err = $proc.StandardError.ReadToEndAsync()
   $next++
  }
  $ready = @($pending | Where-Object { $_.Process.HasExited })
  foreach ($job in $pending) {
   if (!$job.Process.HasExited -and $job.Timer.Elapsed.TotalSeconds -ge $TimeoutSeconds) {
    throw "Timeout seed $($job.Seed), pair $($job.Pair), scenario $($job.Scenario)"
   }
  }
  if ($ready.Count -eq 0) {
   if ($pending.Count -eq 0 -and $next -lt $totalRuns) { Start-Sleep -Milliseconds 500 } else { Start-Sleep -Milliseconds 25 }
   continue
  }
  foreach ($job in $ready) {
   $job.Process.WaitForExit()
   $job.Timer.Stop()
   $stdout = $job.Out.GetAwaiter().GetResult()
   $stderr = $job.Err.GetAwaiter().GetResult()
   $line = ($stdout -split "\r?\n" | Where-Object { $_ -like "LAB_RESULT *" } | Select-Object -Last 1)
   if ($job.Process.ExitCode -ne 0 -or !$line -or ($stdout + $stderr) -match '(?m)^\s*(SCRIPT ERROR:|ERROR:)') {
    throw "Seed $($job.Seed) ($($job.Pair), $($job.Scenario)) failed: $stderr $stdout"
   }
   $raw = $line.Substring(11).Trim()
   $record = $raw | ConvertFrom-Json
   if ($raw.Length -lt 2 -or !$raw.StartsWith("{") -or !$raw.EndsWith("}")) { throw "Invalid LAB_RESULT JSON object" }
   $runtime = [math]::Round($job.Timer.Elapsed.TotalSeconds,2)
   $record | Add-Member -NotePropertyName player_id -NotePropertyValue $job.PlayerId
   $record | Add-Member -NotePropertyName scenario -NotePropertyValue $job.Scenario
   $record | Add-Member -NotePropertyName runtime_seconds -NotePropertyValue $runtime
   # Preserve the original nested Godot JSON; avoid repeatedly serializing the
   # large phase/build snapshots through PowerShell and holding them in memory.
   $metadata = [ordered]@{player_id=$job.PlayerId;scenario=$job.Scenario;runtime_seconds=$runtime} | ConvertTo-Json -Compress
   $completeRaw = $raw.Substring(0,$raw.Length-1) + "," + $metadata.Substring(1)
   if ($checkpointEnabled) { Write-LabCheckpointFile -Path $job.CheckpointPath -Content $completeRaw }
   Add-LabResult -Record $record -Raw $completeRaw -Writer $writer -Results $results -Folder $folder
   $row = $results[$results.Count-1]
   $job.Process.Dispose()
   [void]$pending.Remove($job)
   Write-Host "$($results.Count)/$totalRuns - P$($row.player_id) $($row.profile) $($row.scenario) - $($row.team) - fase $($row.phase) - dia $($row.days_played) - $($row.stop_reason)"
  }
 }
 if ($results.Count -ne $totalRuns) { throw "Incomplete simulation batch." }
 $writer.WriteLine()
 $writer.WriteLine("]")
 $writer.Dispose()
 $writer = $null
 Move-Item -LiteralPath $jsonTemp -Destination $jsonPath -Force
 $finished = $true
} finally {
 foreach ($job in $pending) {
  try {
   if (!$job.Process.HasExited) { $job.Process.Kill(); $job.Process.WaitForExit() }
  } catch {
   Write-Warning "Could not stop simulation process: $_"
  } finally {
   $job.Process.Dispose()
  }
 }
 if ($null -ne $writer) { $writer.Dispose() }
 if ($ownsOutput -and !$finished -and (Test-Path -LiteralPath $jsonTemp)) { Remove-Item -LiteralPath $jsonTemp -Force }
 if ($ownsOutput -and $resource.Samples.Count -gt 0) { $resource.Samples | Export-Csv (Join-Path $folder "resource_usage.csv") -NoTypeInformation -Encoding UTF8 }
}
if ($ProfileEngine) {
 $results | Select-Object player_id,scenario,team,profile,lab_frames,profile_lab_usec,profile_frame_wait_usec,profile_maintenance_usec,profile_snapshot_usec,profile_combat_usec,profile_combat_frames,profile_journey_usec,profile_journey_frames,profile_attack_usec,profile_attack_callbacks,clock_mode,virtual_dispatches | Export-Csv (Join-Path $folder "engine_profile.csv") -NoTypeInformation -Encoding UTF8
}
$groupKey = if ($Matrix -ne "None") { "scenario" } elseif ($allProfilesAndPairs) { "profile" } elseif ($Team -eq "AllPairs") { "team" } else { "profile" }
$summary = $results | Group-Object $groupKey | ForEach-Object {
 $cleared = @($_.Group | Where-Object { $_.campaign_cleared -eq $true })
 $meanClearHours = if ($cleared.Count -gt 0) { [math]::Round(($cleared | Measure-Object campaign_clear_seconds -Average).Average / 3600, 2) } else { $null }
 $meanClearDay = if ($cleared.Count -gt 0) { [math]::Round(($cleared | Measure-Object campaign_clear_day -Average).Average, 2) } else { $null }
 [pscustomobject]@{Group=$_.Name;Players=$_.Count;Cleared=$cleared.Count;ClearRate=[math]::Round(100.0 * $cleared.Count / $_.Count,2);MeanClearHours=$meanClearHours;MeanClearDay=$meanClearDay;MeanCompleted=[math]::Round(($_.Group | Measure-Object best_completed -Average).Average,2);MeanDefeats=[math]::Round(($_.Group | Measure-Object defeats -Average).Average,2);MeanPaidChests=[math]::Round(($_.Group | Measure-Object paid_chests -Average).Average,2);MeanTalents=[math]::Round(($_.Group | Measure-Object talents_spent -Average).Average,2);MeanEnhancements=[math]::Round(($_.Group | Measure-Object enhancements -Average).Average,2);MeanReforges=[math]::Round(($_.Group | Measure-Object reforges -Average).Average,2);MeanBondXP=[math]::Round(($_.Group | Measure-Object bond_xp -Average).Average,2);MeanEnergyEnd=[math]::Round(($_.Group | Measure-Object energy_end -Average).Average,2);MeanSkippedEnergy=[math]::Round(($_.Group | Measure-Object skipped_energy -Average).Average,2);MeanFarmCycles=[math]::Round(($_.Group | Measure-Object farm_cycles -Average).Average,2);MeanFarmHours=[math]::Round(($_.Group | Measure-Object farm_seconds -Average).Average / 3600,2)}
}
$summary | Export-Csv (Join-Path $folder "scenario_summary.csv") -NoTypeInformation -Encoding UTF8
$summary | Format-Table
if ($Matrix -ne "None") {
 # Matched contrasts at each fixed level of the other factors.
 $comparisons = New-Object 'System.Collections.Generic.List[object]'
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
    $comparisons.Add([pscustomobject]@{
     Player=$row.player_id;Team=$row.team;Seed=$row.seed;Factor=$factor;OnScenario=$id;OffScenario=$other
     PhasesOn=$row.best_completed;PhasesOff=$off.best_completed;DeltaPhases=([int]$row.best_completed-[int]$off.best_completed)
     DeltaDefeats=([int]$row.defeats-[int]$off.defeats);DeltaWaves=([int]$row.waves_won-[int]$off.waves_won)
    })
   }
  }
 }
 $comparisons | Export-Csv (Join-Path $folder "paired_comparisons.csv") -NoTypeInformation -Encoding UTF8
 $comparisons | Group-Object OnScenario,OffScenario | ForEach-Object {
  [pscustomobject]@{Contrast=$_.Name;Pairs=$_.Count;MeanDeltaPhases=[math]::Round(($_.Group | Measure-Object DeltaPhases -Average).Average,2);MeanDeltaDefeats=[math]::Round(($_.Group | Measure-Object DeltaDefeats -Average).Average,2)}
 } | Export-Csv (Join-Path $folder "effect_summary.csv") -NoTypeInformation -Encoding UTF8
}
$wallSeconds = [math]::Round(((Get-Date)-$started).TotalSeconds,2)
Write-Host ("Wall time: {0:N1}s; runs: {1}; concurrency limit: {2}" -f $wallSeconds,$totalRuns,$Workers)
$summary | ConvertTo-Html -Title "Beastbound Balance Lab" -PreContent "<h1>Beastbound Balance Lab</h1><p>$Players base players / $totalRuns runs / $Days days / seed $Seed / matrix $Matrix / mode $runMode</p><p>Minutes override: $Minutes / workers: $Workers / polling: $pollingMode / attributes: $attributeMode / farm: $Farm / longest first: $LongestFirst / resource mode: $ResourceMode / peak workers: $($resource.PeakWorkers) / requested initial workers: $InitialWorkers / ticks: $tickMode / clock: $ClockMode / profiling: $profileMode / checkpoint reused: $reused / CPU target: $CpuTarget / RAM reserve MB: $MinFreeRamMB / wall seconds: $wallSeconds</p>" | Set-Content (Join-Path $folder "report.html") -Encoding UTF8

} finally {
 if ($null -ne $lock) { $lock.Dispose() }
}
