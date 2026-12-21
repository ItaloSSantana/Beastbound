param(
    [Parameter(Mandatory = $true)]
    [string]$ZipPath
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$archivePath = (Resolve-Path -LiteralPath $ZipPath).Path
$destination = Join-Path $projectRoot 'ui/dobo_ui'
$files = @{
    'grey_button.png' = 'Buttons/Button3_ultramarine.png'
    'blue_button.png' = 'Buttons/Button7_cyan.png'
    'grey_square.png' = 'Containers/Container3_default.png'
    'grey_banner.png' = 'Headers/Header2_ultramarine.png'
    'grey_surface.png' = 'Containers/Container3_default.png'
    'grey_track.png' = 'Progress_bars/ProgressBarBackground4.png'
    'yellow_fill.png' = 'Progress_bars/ProgressBarMaxFill5_yellow.png'
    'green_fill.png' = 'Progress_bars/ProgressBarMaxFill5_blue.png'
    'grey_star.png' = 'Icons/Shapes/StarShape2_pink.png'
    'round_depth_gradient.png' = 'Buttons/Button3_ultramarine.png'
    'round_depth_border.png' = 'Containers/Container3_blue.png'
}
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [System.IO.Compression.ZipFile]::OpenRead($archivePath)
try {
    $entries = @{}
    foreach ($name in $files.Keys) {
        $suffix = '/' + $files[$name]
        $matches = @($archive.Entries | Where-Object {
            $entryName = $_.FullName.Replace([char]92, [char]47)
            $entryName.EndsWith($suffix, [StringComparison]::Ordinal) -or $entryName.Equals($files[$name], [StringComparison]::Ordinal)
        })
        if ($matches.Count -ne 1) {
            throw "Arquivo ausente ou duplicado no ZIP: $($files[$name])"
        }
        $entries[$name] = $matches[0]
    }
    New-Item -ItemType Directory -Force -Path $destination | Out-Null
    foreach ($name in $files.Keys) {
        $target = Join-Path $destination $name
        [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entries[$name], $target, $true)
    }
    Write-Host "Dobo UI importado em $destination. Abra o projeto no Godot e aguarde a importação."
} finally {
    $archive.Dispose()
}
