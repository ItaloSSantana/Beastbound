param(
 [string]$Godot = "godot",
 [ValidateRange(10,120)][int]$Minutes = 30,
 [int[]]$WorkerCounts = @(3,4,5,6,8),
 [ValidateRange(40,99)][int]$CpuTarget = 85,
 [ValidateRange(512,32768)][int]$MinFreeRamMB = 4096
)
$ErrorActionPreference="Stop"
$root=Split-Path -Parent $PSScriptRoot
$stamp=Get-Date -Format "yyyyMMdd-HHmmss"
$rows=New-Object 'System.Collections.Generic.List[object]'
foreach ($workers in $WorkerCounts) {
 if ($workers -lt 1 -or $workers -gt 32) { throw "Invalid worker count: $workers" }
 $export="balance_lab_bench_${stamp}_w$workers"
 $watch=[System.Diagnostics.Stopwatch]::StartNew()
 & (Join-Path $PSScriptRoot "run_simulation.ps1") -Godot $Godot -Players 10 -Days 1 -Profile Strategic -Team AllPairs -Minutes $Minutes -Seed 1000 -Farm Adaptive -Workers $workers -ResourceMode Balanced -CpuTarget $CpuTarget -MinFreeRamMB $MinFreeRamMB -Export $export
 $watch.Stop()
 $path=Join-Path $root $export
 $samples=@(Import-Csv (Join-Path $path "resource_usage.csv"))
 if ($samples.Count -eq 0) { throw "Resource monitoring unavailable; cannot benchmark safe concurrency." }
 $mean=($samples | ForEach-Object { [double]$_.CpuPercent } | Measure-Object -Average).Average
 $maxCpu=($samples | ForEach-Object { [double]$_.CpuPercent } | Measure-Object -Maximum).Maximum
 $minRam=($samples | ForEach-Object { [double]$_.FreeRamMB } | Measure-Object -Minimum).Minimum
 $peakWorkers=($samples | ForEach-Object { [int]$_.Running } | Measure-Object -Maximum).Maximum
 $rows.Add([pscustomobject]@{WorkersCap=$workers;ObservedWorkers=$peakWorkers;WallSeconds=[math]::Round($watch.Elapsed.TotalSeconds,2);MeanCPU=[math]::Round($mean,1);PeakSampleCPU=$maxCpu;MinFreeRamMB=$minRam;Export=$export})
}
$rows | Sort-Object WallSeconds | Format-Table -AutoSize
# Prefer measured low-pressure configurations, not just shortest runtime.
$best=@($rows | Where-Object { $_.MeanCPU -le $CpuTarget -and $_.MinFreeRamMB -ge $MinFreeRamMB } | Sort-Object WallSeconds | Select-Object -First 1)
if ($best.Count -gt 0) { Write-Host "Recommended worker cap: $($best[0].WorkersCap) (fastest sampled batch within average CPU and RAM targets)." }
else { Write-Warning "No tested configuration met both sampled resource targets. Reduce the worker cap or close background applications." }
$rows | Export-Csv (Join-Path $root "balance_lab_bench_${stamp}_w$($WorkerCounts[0])\benchmark_summary.csv") -NoTypeInformation -Encoding UTF8
