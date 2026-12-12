param(
 [string]$Godot = "godot",
 [ValidateRange(10,120)][int]$Minutes = 60,
 [ValidateRange(1,32)][int]$Workers = 12
)
$ErrorActionPreference = "Stop"
$root=Split-Path -Parent $PSScriptRoot
$stamp=Get-Date -Format "yyyyMMdd-HHmmss"
$ref="balance_lab_v34_${stamp}_ref"
$opt="balance_lab_v34_${stamp}_opt"
$prof="balance_lab_v34_${stamp}_profile"
$runner=Join-Path $PSScriptRoot "run_simulation.ps1"
$common=@{Godot=$Godot;Players=10;Days=1;Profile="Strategic";Team="AllPairs";Minutes=$Minutes;Seed=1000;Farm="Adaptive";Workers=$Workers;InitialWorkers=6;ResourceMode="Balanced";CpuTarget=85;MinFreeRamMB=4096}
& $runner @common -ReferenceTicks -Export $ref
& $runner @common -Checkpoint -Export $opt
& (Join-Path $PSScriptRoot "compare_attribute_runs.ps1") -Reference (Join-Path $root "$ref\players.json") -Candidate (Join-Path $root "$opt\players.json") -SameMode -CompareTicks
$path=Join-Path $root "$opt\players.json"
$before=Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
& $runner @common -Resume -Export $opt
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
