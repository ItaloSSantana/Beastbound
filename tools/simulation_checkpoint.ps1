# Completed-player checkpoints only. No partial battle/save-state serialization.
function Write-LabCheckpointFile {
 param([string]$Path,[string]$Content)
 $temp="$Path.tmp"
 [System.IO.File]::WriteAllText($temp,$Content,(New-Object System.Text.UTF8Encoding($false)))
 # Same directory rename; a completed checkpoint is never overwritten.
 if (Test-Path -LiteralPath $Path) { throw "Checkpoint already exists: $Path" }
 [System.IO.File]::Move($temp,$Path)
}
function Initialize-LabCheckpoint {
 param([string]$Folder,[string]$ProjectRoot,[string]$GodotExe,$Settings,[switch]$Resume)
 $head = & git -C $ProjectRoot rev-parse HEAD
 if ($LASTEXITCODE -ne 0 -or !$head) { throw "Checkpoint mode requires a Git checkout." }
 $dirty = @(& git -C $ProjectRoot status --porcelain --untracked-files=no)
 if ($LASTEXITCODE -ne 0 -or $dirty.Count -gt 0) { throw "Checkpoint mode requires a clean tracked working tree. Commit or stash tracked changes first." }
 $untracked = @(& git -C $ProjectRoot ls-files --others --exclude-standard)
 if ($LASTEXITCODE -ne 0 -or @($untracked | Where-Object { $_ -match '\.(gd|gdshader|tscn|tres|ps1|gdextension|godot)$' }).Count -gt 0) { throw "Checkpoint mode refuses untracked project scripts/scenes/resources. Commit or move them first." }
 $manifest = [ordered]@{Version=1;Commit=([string]$head).Trim();GodotSHA256=(Get-FileHash -LiteralPath $GodotExe -Algorithm SHA256).Hash;Settings=$Settings}
 $json = ConvertTo-Json -InputObject $manifest -Depth 10 -Compress
 $path=Join-Path $Folder "checkpoint_manifest.json"
 if ($Resume) {
  if (!(Test-Path -LiteralPath $path)) { throw "No checkpoint manifest. Start with -Checkpoint and a new export folder." }
  $old=Get-Content -LiteralPath $path -Raw -Encoding UTF8
  if (![string]::Equals($old.Trim(),$json,[System.StringComparison]::Ordinal)) { throw "Checkpoint settings, Git commit or Godot executable differ. Use original inputs/version or a new export folder." }
 } else {
  if ((Test-Path -LiteralPath $path) -or @(Get-ChildItem -LiteralPath $Folder -Filter "run_*.json").Count -gt 0 -or (Test-Path -LiteralPath (Join-Path $Folder "players.json"))) { throw "Checkpoint output already exists. Use -Resume or a new export folder." }
  Write-LabCheckpointFile -Path $path -Content $json
 }
}
function Add-LabResult {
 param($Record,[string]$Raw,$Writer,$Results,[string]$Folder)
 if ($Results.Count -gt 0) { $Writer.WriteLine(",") }
 $Writer.Write($Raw.Trim())
 $row=$Record | Select-Object * -ExcludeProperty timeline,phase_stats,skill_counts,builds,actions,defeat_details,farm_transitions,clock_trace
 $row.team=$row.team -join "+"
 $row.levels=$row.levels -join "+"
 $Results.Add($row)
 $row | Export-Csv (Join-Path $Folder "players.csv") -NoTypeInformation -Encoding UTF8 -Append:($Results.Count -gt 1)
}
