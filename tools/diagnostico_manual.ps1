param(
    [ValidateSet("novo", "ferreiro", "vinculos")]
    [string]$Cenario = "novo"
)
$ErrorActionPreference = "Stop"
$project = Split-Path -Parent $PSScriptRoot
$godot = "D:\Downloads\Godot\Godot_v4.7.2-stable_win64.exe"
if (-not (Test-Path -LiteralPath $godot)) {
    throw "Executável gráfico do Godot não encontrado em $godot."
}
$env:APPDATA = Join-Path $env:LOCALAPPDATA "BeastboundDiagnostic\$Cenario"
New-Item -ItemType Directory -Path $env:APPDATA -Force | Out-Null
$gameArgs = @("--path", $project)
if ($Cenario -eq "ferreiro") {
    $gameArgs += @("--", "--talent-test", "--enhancement-test")
} elseif ($Cenario -eq "vinculos") {
    $gameArgs += @("--", "--talent-test", "--bond-test")
}
& $godot @gameArgs
