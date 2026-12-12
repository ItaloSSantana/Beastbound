param(
 [string]$Godot = "godot",
 [ValidateRange(10,120)][int]$Minutes = 60,
 [ValidateRange(1,32)][int]$Workers = 12,
 [switch]$ContinueLatest
)
$ErrorActionPreference = "Stop"
$root=Split-Path -Parent $PSScriptRoot
$stamp=Get-Date -Format "yyyyMMdd-HHmmss"
$ref="balance_lab_v34_${stamp}_ref"
$opt="balance_lab_v34_${stamp}_opt"
$prof="balance_lab_v34_${stamp}_profile"
$runner=Join-Path $PSScriptRoot "run_simulation.ps1"
$common=@{Godot=$Godot;Players=10;Days=1;Profile="Strategic";Team="AllPairs";Minutes=$Minutes;Seed=1000;Farm="Adaptive";Workers=$Workers;InitialWorkers=6;ResourceMode="Balanced";CpuTarget=85;MinFreeRamMB=4096}
$checkpointExport=$opt
$checkpointCommon=$common.Clone()
if ($ContinueLatest) {
 $latest=Get-ChildItem -LiteralPath $root -Directory -Filter "balance_lab_v34_*_ref" | Sort-Object Name -Descending | Select-Object -First 1
 if ($null -eq $latest) { throw "No previous V3.4 reference batch found." }
 $ref=$latest.Name
 $opt=$ref -replace '_ref
$after=Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
$byId=@{}
foreach ($row in $before) { $byId[[string]$row.player_id]=$row }
foreach ($row in $after) {
 $original=$byId[[string]$row.player_id]
 if ($null -eq $original -or (ConvertTo-Json -InputObject $original -Depth 100 -Compress) -cne (ConvertTo-Json -InputObject $row -Depth 100 -Compress)) { throw "Checkpoint restored record differs: $($row.player_id)" }
}
if (@($after).Count -ne 10 -or @($before).Count -ne 10) { throw "Checkpoint result count differs." }
Write-Host "PASS: completed checkpoint reuse reproduced all ten records exactly."
& $runner @common -ProfileEngine -Export $prof
Write-Host "Profile: $prof\engine_profile.csv"
Write-Host "Reference: $ref\report.html"
Write-Host "Optimized: $opt\report.html"
Write-Host "Checkpoint: $checkpointExport\report.html (wall time is resume only)"
,'_opt'
 foreach ($dir in @($ref,$opt)) {
  if (!(Test-Path -LiteralPath (Join-Path $root "$dir\players.json"))) { throw "Missing completed report: $dir\players.json" }
  $previous=Get-Content -LiteralPath (Join-Path $root "$dir\players.json") -Raw -Encoding UTF8 | ConvertFrom-Json
  if (@($previous).Count -ne 10 -or @($previous | Where-Object { $_.minutes_per_day -ne $Minutes -or $_.profile -ne "Strategic" -or $_.farm_mode -ne "Adaptive" -or $_.days -ne 1 -or $_.seed -ne 1000 }).Count -gt 0) { throw "Previous report does not match validation parameters: $dir" }
 }
 Write-Host "Reusing existing comparison: $ref / $opt"
 # Old checkpoint manifests intentionally reject a different Git commit.
 # Test recovery in a new short batch on the current commit.
 $checkpointExport="balance_lab_v34_${stamp}_checkpoint"
 $checkpointCommon["Minutes"]=10
} else {
 & $runner @common -ReferenceTicks -Export $ref
 & $runner @common -Checkpoint -Export $opt
}
& (Join-Path $PSScriptRoot "compare_attribute_runs.ps1") -Reference (Join-Path $root "$ref\players.json") -Candidate (Join-Path $root "$opt\players.json") -SameMode -CompareTicks
if ($ContinueLatest) { & $runner @checkpointCommon -Checkpoint -Export $checkpointExport }
$path=Join-Path $root "$checkpointExport\players.json"
$before=Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
& $runner @checkpointCommon -Resume -Export $checkpointExport
$after=Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
$byId=@{}
foreach ($row in $before) { $byId[[string]$row.player_id]=$row }
foreach ($row in $after) {
 $original=$byId[[string]$row.player_id]
 if ($null -eq $original -or (ConvertTo-Json -InputObject $original -Depth 100 -Compress) -cne (ConvertTo-Json -InputObject $row -Depth 100 -Compress)) { throw "Checkpoint restored record differs: $($row.player_id)" }
}
if (@($after).Count -ne 10 -or @($before).Count -ne 10) { throw "Checkpoint result count differs." }
Write-Host "PASS: completed checkpoint reuse reproduced all ten records exactly."
& $runner @common -ProfileEngine -Export $prof
Write-Host "Profile: $prof\engine_profile.csv"
Write-Host "Reference: $ref\report.html"
Write-Host "Optimized: $opt\report.html (current wall time is resume only; see previous console output for original batch)"
