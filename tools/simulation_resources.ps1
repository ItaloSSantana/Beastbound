# Windows resource-aware launch scheduling. Never kills or changes simulation ticks.
function New-SimulationResourceState {
 param([string]$Mode,[int]$RequestedWorkers,[int]$InitialWorkers=0,[int]$CpuTarget,[int]$MinFreeRamMB)
 $logical = [math]::Max(1,[Environment]::ProcessorCount)
 $physical = [math]::Max(1,[int][math]::Floor($logical / 2))
 if ($Mode -eq "Balanced") {
  try {
   $cpus = @(Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop)
   $detected = ($cpus | Measure-Object NumberOfCores -Sum).Sum
   if ($detected -gt 0) { $physical = [math]::Min($logical,[int]$detected) }
  } catch { Write-Warning "Physical core detection unavailable; using conservative estimate." }
 }
 $automatic = [math]::Max(1,[math]::Min($physical - 1,$logical - 2))
 $maxWorkers = if ($RequestedWorkers -gt 0) { $RequestedWorkers } elseif ($Mode -eq "Balanced") { $automatic } else { 1 }
 $maxWorkers = [math]::Min(32,$maxWorkers)
 $initial = if ($InitialWorkers -gt 0) { [math]::Min($InitialWorkers,$maxWorkers) } else { [math]::Min(3,$maxWorkers) }
 [pscustomobject]@{
  Mode=$Mode; PhysicalCores=$physical; LogicalCores=$logical; MaxWorkers=$maxWorkers
  CurrentLimit= $(if ($Mode -eq "Balanced") { $initial } else { $maxWorkers })
  CpuTarget=$CpuTarget; MinFreeRamMB=$MinFreeRamMB; LastSample=[datetime]::MinValue
  CpuPercent=-1; FreeRamMB=-1; MonitorAvailable=$false; SampleFailures=0; LowLoadSamples=0
  PeakWorkers=0; LastNotice=[datetime]::MinValue; Samples=(New-Object 'System.Collections.Generic.List[object]')
 }
}
function Update-SimulationResources {
 param($State,[int]$Running)
 if ($State.Mode -ne "Balanced") { return }
 $now = Get-Date
 if (($now-$State.LastSample).TotalSeconds -lt 3) { return }
 $State.LastSample=$now
 try {
  $cpu = Get-CimInstance -ClassName Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'" -ErrorAction Stop
  $memory = Get-CimInstance -ClassName Win32_PerfFormattedData_PerfOS_Memory -ErrorAction Stop
  if ($null -eq $cpu.PercentProcessorTime -or $null -eq $memory.AvailableMBytes) { throw "Performance counters unavailable" }
  $State.CpuPercent=[int]$cpu.PercentProcessorTime
  $State.FreeRamMB=[int]$memory.AvailableMBytes
  $State.MonitorAvailable=$true
  $State.SampleFailures=0
  if ($State.CpuPercent -ge $State.CpuTarget -or $State.FreeRamMB -lt $State.MinFreeRamMB) {
   $State.LowLoadSamples=0
   $State.CurrentLimit=[math]::Max(1,$State.CurrentLimit-1)
  } elseif ($State.CpuPercent -le ($State.CpuTarget-12) -and $State.FreeRamMB -ge ($State.MinFreeRamMB+512)) {
   $State.LowLoadSamples++
   if ($State.LowLoadSamples -ge 2) {
    $State.CurrentLimit=[math]::Min($State.MaxWorkers,$State.CurrentLimit+1)
    $State.LowLoadSamples=0
   }
  } else { $State.LowLoadSamples=0 }
  $State.Samples.Add([pscustomobject]@{Timestamp=$now.ToString("o");CpuPercent=$State.CpuPercent;FreeRamMB=$State.FreeRamMB;Running=$Running;WorkerLimit=$State.CurrentLimit})
 } catch {
  $State.MonitorAvailable=$false
  $State.SampleFailures++
  $State.LowLoadSamples=0
  $State.CurrentLimit=[math]::Min($State.MaxWorkers,2)
  if ($State.SampleFailures -eq 1) { Write-Warning "Resource monitor failed; falling back to at most two workers: $_" }
 }
}
function Test-SimulationLaunch {
 param($State,[int]$Running)
 if ($Running -ge $State.CurrentLimit) { return $false }
 if ($State.Mode -ne "Balanced" -or !$State.MonitorAvailable) { return $true }
 if ($State.CpuPercent -ge $State.CpuTarget -or $State.FreeRamMB -lt ($State.MinFreeRamMB+256)) {
  $now=Get-Date
  if (($now-$State.LastNotice).TotalSeconds -ge 15) {
   Write-Host "Waiting to launch: CPU $($State.CpuPercent)%, free RAM $($State.FreeRamMB) MB; $Running running."
   $State.LastNotice=$now
  }
  return $false
 }
 # Reserve an extra margin for each worker launched between samples.
 $State.FreeRamMB=[math]::Max(0,$State.FreeRamMB-256)
 return $true
}
