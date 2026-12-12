param(
 [string]$Godot = "godot",
 [ValidateRange(10,120)][int]$Minutes = 60,
 [ValidateRange(1,32)][int]$Workers = 6,
 [switch]$ContinueLatest,
 [ValidateSet("Virtual","Fast")][string]$CandidateClock = "Virtual"
)
$ErrorActionPreference="Stop"
$root=Split-Path -Parent $PSScriptRoot
$stamp=Get-Date -Format "yyyyMMdd-HHmmss"
$native="balance_lab_v35_${stamp}_native"
$virtual="balance_lab_v35_${stamp}_$($CandidateClock.ToLowerInvariant())"
$runner=Join-Path $PSScriptRoot "run_simulation.ps1"
$common=@{Godot=$Godot;Players=10;Days=1;Profile="Strategic";Team="AllPairs";Minutes=$Minutes;Seed=1000;Farm="Adaptive";Workers=$Workers;InitialWorkers=6;ResourceMode="Balanced";CpuTarget=85;MinFreeRamMB=4096}
if ($ContinueLatest) {
 $previous = Get-ChildItem -LiteralPath $root -Directory -Filter "balance_lab_v35_*_native" | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName "players.json") -PathType Leaf } | Sort-Object Name -Descending | Select-Object -First 1
 if ($null -eq $previous) { throw "No completed V3.5 native reference found." }
 $native=$previous.Name
 $records=Get-Content -LiteralPath (Join-Path $previous.FullName "players.json") -Raw -Encoding UTF8 | ConvertFrom-Json
 if (@($records).Count -ne 10 -or @($records | Where-Object { $_.clock_mode -ne "Native" -or $_.schema -ne 7 -or $_.minutes_per_day -ne $Minutes -or $_.profile -ne "Strategic" -or $_.seed -ne 1000 -or $_.days -ne 1 -or $_.farm_mode -ne "Adaptive" -or $_.attribute_mode -ne "Cached" -or $_.tick_mode -ne "Optimized" -or $_.gear_mode -ne "On" -or $_.talent_mode -ne "Auto" -or $_.bond_mode -ne "On" -or $_.run_mode -ne "FixedDuration" }).Count -gt 0) {
  throw "Existing native reference has different validation settings. Run without -ContinueLatest."
 }
 Write-Host "Reusing native reference: $native"
} else {
 & $runner @common -ClockMode Native -Export $native
}
& $runner @common -ClockMode $CandidateClock -Export $virtual
& (Join-Path $PSScriptRoot "compare_attribute_runs.ps1") -Reference (Join-Path $root "$native\players.json") -Candidate (Join-Path $root "$virtual\players.json") -SameMode -CompareClocks
Write-Host "Clock comparison complete: $native / $virtual"
if ($CandidateClock -eq "Fast") {
 $records=Get-Content -LiteralPath (Join-Path $root "$virtual\players.json") -Raw -Encoding UTF8 | ConvertFrom-Json
 $batched=($records | Measure-Object fast_batched_ticks -Sum).Sum
 $total=($records | Measure-Object lab_frames -Sum).Sum
 if ($batched -le 0 -or $total -le 0) { throw "Fast mode did not exercise quiet tick batching." }
 $journey=($records | Measure-Object fast_journey_ticks -Sum).Sum
 $victory=($records | Measure-Object fast_victory_ticks -Sum).Sum
 $combat=($records | Measure-Object fast_combat_ticks -Sum).Sum
 if ($journey -le 0 -or $victory -le 0 -or $combat -le 0 -or ($journey+$victory+$combat) -ne $batched) { throw "Fast mode batch coverage/accounting failed." }
 Write-Host ("Batched logical ticks: {0:N0}/{1:N0} ({2:N2}%)" -f $batched,$total,(100.0*$batched/$total))
 Write-Host ("Journey/encounter: {0:N0}; victory: {1:N0}; combat: {2:N0}" -f $journey,$victory,$combat)
}
