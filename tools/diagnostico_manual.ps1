param(
    [ValidateSet("novo", "recrutamento", "campanha", "dificil", "extremo", "inventario", "reserva", "loot", "ferreiro", "vinculos", "completo", "backup", "offline")]
    [string]$Cenario = "novo"
)
$ErrorActionPreference = "Stop"
$project = Split-Path -Parent $PSScriptRoot
$godot = "D:\Downloads\Godot\Godot_v4.7.2-stable_win64.exe"
$console = "D:\Downloads\Godot\Godot_v4.7.2-stable_win64_console.exe"
if (-not (Test-Path -LiteralPath $godot) -or -not (Test-Path -LiteralPath $console)) {
    throw "Executáveis do Godot 4.7.2 não encontrados."
}
$env:APPDATA = Join-Path $env:LOCALAPPDATA "BeastboundDiagnostic\$Cenario"
$env:BEASTBOUND_DIAGNOSTIC = "1"
$env:BEASTBOUND_SCENARIO = $Cenario
New-Item -ItemType Directory -Path $env:APPDATA -Force | Out-Null
$marker = Join-Path $env:APPDATA "perfil-preparado.txt"
if ($Cenario -notin @("novo", "ferreiro", "vinculos") -and -not (Test-Path -LiteralPath $marker)) {
    & $console --headless --path $project --script res://tools/diagnostico_preparar.gd
    if ($LASTEXITCODE -ne 0) { throw "Preparação do cenário falhou." }
    Set-Content -LiteralPath $marker -Value $Cenario -Encoding UTF8
}
if ($Cenario -eq "completo") {
    $skillsMarker = Join-Path $env:APPDATA "habilidades-preparadas-v2.txt"
    if (-not (Test-Path -LiteralPath $skillsMarker)) {
        $env:BEASTBOUND_DIAGNOSTIC_REPAIR = "skills"
        try {
            & $console --headless --path $project --script res://tools/diagnostico_preparar.gd
            if ($LASTEXITCODE -ne 0) { throw "Preparação das habilidades falhou." }
            Set-Content -LiteralPath $skillsMarker -Value "ok" -Encoding UTF8
        } finally {
            Remove-Item Env:BEASTBOUND_DIAGNOSTIC_REPAIR -ErrorAction SilentlyContinue
        }
    }
}
$gameArgs = @("--path", $project)
if ($Cenario -eq "ferreiro") {
    $gameArgs += @("--", "--talent-test", "--enhancement-test")
} elseif ($Cenario -eq "vinculos") {
    $gameArgs += @("--", "--talent-test", "--bond-test")
}
& $godot @gameArgs
