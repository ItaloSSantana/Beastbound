[CmdletBinding()]
param([string]$Pacote = "")
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path -LiteralPath (Join-Path $root "project.godot") -PathType Leaf)) {
    throw "Raiz do Beastbound nao encontrada: $root"
}
if ([string]::IsNullOrWhiteSpace($Pacote)) {
    $downloads = Join-Path $HOME "Downloads"
    $candidates = @(
        (Join-Path $root "Beastbound_Perfil_PNG.zip"),
        (Join-Path $downloads "Beastbound_Perfil_PNG.zip")
    )
    $Pacote = $candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    if (-not $Pacote -and (Test-Path -LiteralPath $downloads)) {
        $latest = Get-ChildItem -LiteralPath $downloads -Filter "Beastbound_Perfil_PNG*.zip" -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($latest) { $Pacote = $latest.FullName }
    }
}
if (-not $Pacote -or -not (Test-Path -LiteralPath $Pacote -PathType Leaf)) {
    throw 'Pacote nao encontrado. Baixe Beastbound_Perfil_PNG.zip ou passe -Pacote "C:\caminho\arquivo.zip".'
}
$Pacote = (Resolve-Path -LiteralPath $Pacote).Path
$expected = @(
    "action_tile.png",
    "campaign_tile.png",
    "close.png",
    "emblem.png",
    "frame.png",
    "icon_armor.png",
    "icon_bestiary.png",
    "icon_cards.png",
    "icon_chain.png",
    "icon_chest.png",
    "icon_extreme.png",
    "icon_gear.png",
    "icon_hard.png",
    "icon_help.png",
    "icon_hourglass.png",
    "icon_lightning.png",
    "icon_mission.png",
    "icon_normal.png",
    "icon_party.png",
    "icon_pencil.png",
    "icon_scroll.png",
    "icon_skull.png",
    "icon_swords.png",
    "icon_target.png",
    "icon_trophy.png",
    "identity.png",
    "section_campaign.png",
    "section_shortcuts.png",
    "section_stats.png",
    "shortcut_bestiary.png",
    "shortcut_cards.png",
    "shortcut_gear.png",
    "shortcut_help.png",
    "shortcut_scroll.png",
    "shortcut_swords.png",
    "shortcut_target.png",
    "shortcut_trophy.png",
    "stat_tile.png",
    "title.png"
)
$temp = Join-Path ([IO.Path]::GetTempPath()) ("BeastboundProfileArt-" + [guid]::NewGuid().ToString("N"))
$target = Join-Path $root "ui/emerald/profile_reference"
try {
    Expand-Archive -LiteralPath $Pacote -DestinationPath $temp
    $source = Join-Path $temp "ui/emerald/profile_reference"
    foreach ($name in $expected) {
        $file = Join-Path $source $name
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "PNG ausente no pacote: $name" }
        $bytes = [IO.File]::ReadAllBytes($file)
        if ($bytes.Length -lt 24 -or [BitConverter]::ToString($bytes, 0, 8) -ne "89-50-4E-47-0D-0A-1A-0A") {
            throw "PNG invalido: $name"
        }
    }
    New-Item -ItemType Directory -Path $target -Force | Out-Null
    foreach ($name in $expected) {
        Copy-Item -LiteralPath (Join-Path $source $name) -Destination (Join-Path $target $name) -Force
    }
    $installed = @($expected | Where-Object { Test-Path -LiteralPath (Join-Path $target $_) -PathType Leaf })
    if ($installed.Count -ne $expected.Count) { throw "Instalacao incompleta." }
    Write-Host "PNG instalados: $($installed.Count)/$($expected.Count)" -ForegroundColor Green
    Write-Host "Destino: $target"
    Write-Host "Abra novamente o Godot e confira a linha Beastbound Perfil: PNG 39/39."
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
