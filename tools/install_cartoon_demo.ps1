param(
    [Parameter(Mandatory=$true)][string]$DemoZip
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$root = Split-Path -Parent $PSScriptRoot
$dest = Join-Path $root 'ui/cartoon_demo'
$files = @(
    'Buttons/Button2_ultramarine.png',
    'Buttons/PatternButtons/PatternLongButton2_green.png',
    'Item_slots/itemSlot_default.png',
    'Buttons/SquareButtons/SquareButton3_green.png',
    'Headers/Header2_ultramarine.png',
    'Containers/Container3_default.png',
    'Progress_bars/ProgressBarBackground4.png',
    'Progress_bars/ProgressBarMaxFill5_yellow.png'
)
$archive = [System.IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $DemoZip).Path)
try {
    $selected = @()
    foreach ($relative in $files) {
        $match = @($archive.Entries | Where-Object {
            $_.FullName -eq $relative -or $_.FullName.EndsWith('/' + $relative)
        })
        if ($match.Count -ne 1) { throw "Arquivo ausente ou duplicado: $relative" }
        $selected += $match[0]
    }
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    foreach ($entry in $selected) {
        $target = Join-Path $dest $entry.Name
        [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $target, $true)
        Write-Host "Instalado: $($entry.Name)"
    }
} finally {
    $archive.Dispose()
}
Write-Host 'Demo instalada localmente. Abra o projeto no Godot para importar os PNGs e teste Aventura. Não publique estes assets.'
