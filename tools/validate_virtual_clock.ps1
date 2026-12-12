param(
 [string]$Godot = "godot",
 [ValidateRange(10,120)][int]$Minutes = 60,
 [ValidateRange(1,32)][int]$Workers = 6
)
$ErrorActionPreference="Stop"
$root=Split-Path -Parent $PSScriptRoot
$stamp=Get-Date -Format "yyyyMMdd-HHmmss"
$native="balance_lab_v35_${stamp}_native"
$virtual="balance_lab_v35_${stamp}_virtual"
$runner=Join-Path $PSScriptRoot "run_simulation.ps1"
$common=@{Godot=$Godot;Players=10;Days=1;Profile="Strategic";Team="AllPairs";Minutes=$Minutes;Seed=1000;Farm="Adaptive";Workers=$Workers;InitialWorkers=6;ResourceMode="Balanced";CpuTarget=85;MinFreeRamMB=4096}
& $runner @common -ClockMode Native -Export $native
& $runner @common -ClockMode Virtual -Export $virtual
& (Join-Path $PSScriptRoot "compare_attribute_runs.ps1") -Reference (Join-Path $root "$native\players.json") -Candidate (Join-Path $root "$virtual\players.json") -SameMode -CompareClocks
Write-Host "Clock comparison complete: $native / $virtual"
