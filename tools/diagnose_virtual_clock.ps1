param(
 [string]$Godot = "godot",
 [ValidateRange(1,120)][int]$Minutes = 60,
 [string]$Team = "tigran+luma"
)
$ErrorActionPreference="Stop"
$root=Split-Path -Parent $PSScriptRoot
$stamp=Get-Date -Format "yyyyMMdd-HHmmss"
$native="balance_lab_trace_${stamp}_native"
$virtual="balance_lab_trace_${stamp}_virtual"
$runner=Join-Path $PSScriptRoot "run_simulation.ps1"
$common=@{Godot=$Godot;Players=1;Days=1;Profile="Strategic";Team=$Team;Minutes=$Minutes;Seed=1000;Farm="Adaptive";Workers=1;ResourceMode="Balanced";ClockTrace=$true}
& $runner @common -ClockMode Native -Export $native
& $runner @common -ClockMode Virtual -Export $virtual
$left=Get-Content -LiteralPath (Join-Path $root "$native\players.json") -Raw -Encoding UTF8 | ConvertFrom-Json
$right=Get-Content -LiteralPath (Join-Path $root "$virtual\players.json") -Raw -Encoding UTF8 | ConvertFrom-Json
$a=@($left)[0].clock_trace
$b=@($right)[0].clock_trace
Write-Host "Trace records: Native=$($a.Count), Virtual=$($b.Count)"
# Report first event tick divergence and first event payload divergence separately.
$ae=@($a | Where-Object { $_.kind -notin @("before_tick","after_tick") })
$be=@($b | Where-Object { $_.kind -notin @("before_tick","after_tick") })
$limit=[math]::Min($ae.Count,$be.Count)
$timingFound=$false
$contentFound=$false
for ($i=0; $i -lt $limit; $i++) {
 $x=$ae[$i]; $y=$be[$i]
 if (!$timingFound -and ($x.tick -ne $y.tick -or $x.active_seconds_raw -ne $y.active_seconds_raw)) {
  Write-Host "First event timing difference at index $i"
  Write-Host (ConvertTo-Json -InputObject $x -Depth 20 -Compress)
  Write-Host (ConvertTo-Json -InputObject $y -Depth 20 -Compress)
  $timingFound=$true
 }
 if (!$contentFound -and ($x.kind -ne $y.kind -or $x.phase -ne $y.phase -or $x.wave -ne $y.wave -or (ConvertTo-Json -InputObject $x.payload -Depth 20 -Compress) -cne (ConvertTo-Json -InputObject $y.payload -Depth 20 -Compress))) {
  Write-Host "First event content difference at index $i"
  Write-Host (ConvertTo-Json -InputObject $x -Depth 20 -Compress)
  Write-Host (ConvertTo-Json -InputObject $y -Depth 20 -Compress)
  $contentFound=$true
 }
 if ($timingFound -and $contentFound) { break }
}
$zip=Join-Path $root "diagnostico_clock_v35_${stamp}.zip"
Compress-Archive -Path @((Join-Path $root $native),(Join-Path $root $virtual)) -DestinationPath $zip
Write-Host "Diagnostic archive: $zip"
if ($ae.Count -ne $be.Count -or $timingFound -or $contentFound) { throw "Clock trace differs. Send the diagnostic archive above." }
Write-Host "PASS: all traced event timings and payloads match."
& (Join-Path $PSScriptRoot "compare_attribute_runs.ps1") -Reference (Join-Path $root "$native\players.json") -Candidate (Join-Path $root "$virtual\players.json") -SameMode -CompareClocks
