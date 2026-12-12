param(
 [string]$Godot = "godot",
 [ValidateRange(10,120)][int]$Minutes = 120,
 [ValidateRange(20,10000)][int]$Players = 30,
 [int[]]$WorkerCounts = @(6,8,10,12),
 [ValidateRange(40,99)][int]$CpuTarget = 85,
 [ValidateRange(512,32768)][int]$MinFreeRamMB = 4096
)
$ErrorActionPreference="Stop"
if ($Players % 10 -ne 0) { throw "Benchmark Players must be a multiple of ten for complete pair/seed blocks." }
if ($WorkerCounts.Count -eq 0 -or ($WorkerCounts | Measure-Object -Maximum).Maximum -ge $Players) { throw "Use more players than the largest worker cap." }
$root=Split-Path -Parent $PSScriptRoot
$stamp=Get-Date -Format "yyyyMMdd-HHmmss"
$rows=New-Object 'System.Collections.Generic.List[object]'
$baseline=$null
foreach ($workers in $WorkerCounts) {
 if ($workers -lt 1 -or $workers -gt 32) { throw "Invalid worker count: $workers" }
 $export="balance_lab_bench_${stamp}_w$workers"
 $watch=[System.Diagnostics.Stopwatch]::StartNew()
 & (Join-Path $PSScriptRoot "run_simulation.ps1") -Godot $Godot -Players $Players -Days 1 -Profile Strategic -Team AllPairs -Minutes $Minutes -Seed 1000 -Farm Adaptive -Workers $workers -ResourceMode Balanced -InitialWorkers 6 -CpuTarget $CpuTarget -MinFreeRamMB $MinFreeRamMB -Export $export
 $watch.Stop()
 $path=Join-Path $root $export
 $report=Join-Path $path "players.json"
 if ($null -eq $baseline) { $baseline=$report } else {
  & (Join-Path $PSScriptRoot "compare_attribute_runs.ps1") -Reference $baseline -Candidate $report -SameMode
 }
 $samples=@(Import-Csv (Join-Path $path "resource_usage.csv"))
 if ($samples.Count -eq 0) { throw "Resource monitoring unavailable; cannot benchmark safe concurrency." }
 $mean=($samples | ForEach-Object { [double]$_.CpuPercent } | Measure-Object -Average).Average
 $maxCpu=($samples | ForEach-Object { [double]$_.CpuPercent } | Measure-Object -Maximum).Maximum
 $minRam=($samples | ForEach-Object { [double]$_.FreeRamMB } | Measure-Object -Minimum).Minimum
 $html=Get-Content -LiteralPath (Join-Path $path "report.html") -Raw
 if ($html -notmatch "peak workers: (\d+)") { throw "Missing peak worker count in report." }
 $peakWorkers=[int]$Matches[1]
 $atCap=@($samples | Where-Object { [int]$_.Running -ge $workers }).Count
 $overTarget=100.0 * @($samples | Where-Object { [double]$_.CpuPercent -ge $CpuTarget }).Count / $samples.Count
 $rows.Add([pscustomobject]@{WorkersCap=$workers;ObservedWorkers=$peakWorkers;SamplesAtCap=$atCap;Players=$Players;Minutes=$Minutes;WallSeconds=[math]::Round($watch.Elapsed.TotalSeconds,2);MeanCPU=[math]::Round($mean,1);PeakSampleCPU=$maxCpu;SamplesOverTargetPct=[math]::Round($overTarget,1);Samples=$samples.Count;MinFreeRamMB=$minRam;Export=$export})
}
$rows | Sort-Object WallSeconds | Format-Table -AutoSize
# Prefer measured low-pressure configurations, not just shortest runtime.
$eligible=@($rows | Where-Object { $_.MeanCPU -le $CpuTarget -and $_.SamplesOverTargetPct -le 10 -and $_.MinFreeRamMB -ge $MinFreeRamMB })
$best=@()
if ($eligible.Count -gt 0) {
 $fastest=($eligible | Measure-Object WallSeconds -Minimum).Minimum
 # Within 3% of the fastest, prefer the lower cap to reduce contention.
 $best=@($eligible | Where-Object { $_.WallSeconds -le 1.03*$fastest } | Sort-Object WorkersCap,WallSeconds | Select-Object -First 1)
}
if ($best.Count -gt 0) { Write-Host "Recommended worker cap: $($best[0].WorkersCap) (within 3% of fastest eligible batch; prefer lower cap)." }
else { Write-Warning "No tested configuration met both sampled resource targets. Reduce the worker cap or close background applications." }
foreach ($row in $rows) {
 if ($row.SamplesAtCap -lt 3) { Write-Warning "Cap $($row.WorkersCap) was not sustained for three samples; interpret as adaptive-limit performance, not a fixed-concurrency benchmark." }
}
$rows | Export-Csv (Join-Path $root "balance_lab_bench_${stamp}_w$($WorkerCounts[0])\benchmark_summary.csv") -NoTypeInformation -Encoding UTF8
