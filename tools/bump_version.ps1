param([switch]$KeepNumber, [string]$DisplayVersion = "", [string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = "Stop"

# Sobe a versão do jogo em um (0.6 -> 0.7) e grava data/build_info.json para o menu mostrar.
# O Android só instala por cima se version/code crescer; version/name e config/version acompanham: code 7 = 0.7.
$presets = Join-Path $ProjectRoot 'export_presets.cfg'
$project = Join-Path $ProjectRoot 'project.godot'

$presetsText = [IO.File]::ReadAllText($presets)
$newCode = [int]([regex]::Match($presetsText, '(?m)^version/code=(\d+)').Groups[1].Value)
$currentLabel = [regex]::Match($presetsText, '(?m)^version/name="([^"]*)"').Groups[1].Value
if ($newCode -lt 1 -or $currentLabel -notmatch '^(0|[1-9][0-9]{0,3})\.(0|[1-9][0-9]?)$') { throw 'Versao Android atual invalida.' }
if ($KeepNumber -and $DisplayVersion) { throw 'Nao combine KeepNumber com uma nova versao publica.' }
if ($DisplayVersion -and $DisplayVersion -notmatch '^(0|[1-9][0-9]{0,3})\.(0|[1-9][0-9]?)$') { throw 'Versao publica Android invalida.' }
$newVersion = $currentLabel
if (-not $KeepNumber) {
	$newCode++
	$pieces = $currentLabel.Split('.')
	$major = [int]$pieces[0]
	$minor = [int]$pieces[1] + 1
	if ($minor -eq 100) { $major++; $minor = 0 }
	$newVersion = if ($DisplayVersion) { $DisplayVersion } else { "{0}.{1}" -f $major, $minor }
}
if ($newCode -gt 100000) { throw 'Codigo de instalacao Android fora da faixa.' }

$presetsText = [regex]::Replace($presetsText, 'version/code=\d+', "version/code=$newCode")
$presetsText = [regex]::Replace($presetsText, 'version/name="[^"]*"', "version/name=""$newVersion""")
[IO.File]::WriteAllText($presets, $presetsText)

$projectText = [IO.File]::ReadAllText($project)
$projectText = [regex]::Replace($projectText, '(?m)^config/version="[^"]*"', "config/version=""$newVersion""")
if ($projectText -match '(?m)^config/ucla35_android_version_code=\d+(?=\r?$)') {
	$projectText = [regex]::Replace($projectText, '(?m)^config/ucla35_android_version_code=\d+(?=\r?$)', "config/ucla35_android_version_code=$newCode")
} else {
	$projectText = [regex]::Replace($projectText, '(?m)^(config/version="[^"]*")(?=\r?$)', ('$' + '{1}' + [Environment]::NewLine + "config/ucla35_android_version_code=$newCode"))
}
[IO.File]::WriteAllText($project, $projectText)

$commit = (git -C $ProjectRoot rev-parse --short HEAD).Trim()
if ((git -C $ProjectRoot status --porcelain) -ne $null) { $commit = "$commit*" }
$builtAt = Get-Date -Format 'dd/MM HH:mm'
$info = "{`"version`": `"$newVersion`", `"built_at`": `"$builtAt`", `"commit`": `"$commit`"}"
[IO.File]::WriteAllText((Join-Path $ProjectRoot 'data/build_info.json'), $info)

Write-Output "Versao $newVersion (codigo Android $newCode, $builtAt, $commit)"
