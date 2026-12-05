param(
    [string]$MinimumApk = "0.1",
    [switch]$BumpVersion
)
$ErrorActionPreference = "Stop"
Set-Location (Split-Path $PSScriptRoot -Parent)

$godotCommand = Get-Command godot.cmd -ErrorAction SilentlyContinue | Select-Object -First 1
$godotPath = if ($godotCommand) { $godotCommand.Source } else { $null }
if (!$godotPath -or !(Test-Path -LiteralPath $godotPath)) {
    $godotCandidates = @(
        (Join-Path $env:USERPROFILE "tools/godot/Godot_v4.7.2-stable_win64_console.exe"),
        (Join-Path $env:LOCALAPPDATA "Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe")
    )
    $godotPath = $godotCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}
if (!$godotPath) { throw "Não encontrei o Godot 4.7.2. Instale-o ou configure godot.cmd no PATH." }

if ($BumpVersion) {
    $presetPath = Join-Path (Get-Location) "export_presets.cfg"
    $projectPath = Join-Path (Get-Location) "project.godot"
    $presetText = [IO.File]::ReadAllText($presetPath)
    $projectText = [IO.File]::ReadAllText($projectPath)
    $originalPresetText = $presetText
    $originalProjectText = $projectText
    $codeMatch = [regex]::Match($presetText, 'version/code=(\d+)')
    $versionMatch = [regex]::Match($projectText, 'config/version="(\d+)\.(\d+)"')
    if (!$codeMatch.Success -or !$versionMatch.Success) {
        throw "Não consegui ler version/code do preset Android e config/version do projeto."
    }
    $nextCode = [int]$codeMatch.Groups[1].Value + 1
    $nextVersion = "$($versionMatch.Groups[1].Value).$nextCode"
    $presetText = $presetText -replace 'version/code=\d+', "version/code=$nextCode"
    $presetText = $presetText -replace 'version/name="[^"]*"', ('version/name="' + $nextVersion + '"')
    $projectText = $projectText -replace 'config/version="[^"]*"', ('config/version="' + $nextVersion + '"')
    [IO.File]::WriteAllText($presetPath, $presetText)
    [IO.File]::WriteAllText($projectPath, $projectText)
    $MinimumApk = $nextVersion
    Write-Output "Versão UCLA 3: $nextVersion (Android version code $nextCode)."
}

function Invoke-Native {
    param([string]$Program, [string[]]$Arguments)
    & $Program @Arguments
    if ($LASTEXITCODE -eq -1073741819 -and $Arguments -contains "--import" -and (Test-Path ".godot/global_script_class_cache.cfg")) { Write-Warning "Godot encerrou durante a saída da importação. O export validará o cache."; return }
    if ($LASTEXITCODE -ne 0) { throw "$Program falhou com código $LASTEXITCODE." }
}

try {
    $keys = Join-Path (Get-Location) ".release-keys"
    New-Item -ItemType Directory -Force $keys, build/android, build/update | Out-Null
    Invoke-Native node @("tools/sign_update.cjs", "init")
    $store = Join-Path $keys "ucla3.p12"
    $password = Join-Path $keys "android-password.txt"
    if (!(Test-Path -LiteralPath $store)) {
        if (Test-Path -LiteralPath "build/android/ucla3.apk") { throw "Restaure a chave original do APK." }
        if (!(Test-Path -LiteralPath $password)) {
            $bytes = New-Object byte[] 32
            $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
            $rng.GetBytes($bytes)
            $rng.Dispose()
            [IO.File]::WriteAllText($password, [Convert]::ToBase64String($bytes))
        }
        $env:UCLA3_KEY_PASSWORD = [IO.File]::ReadAllText($password).Trim()
        Invoke-Native keytool @("-genkeypair", "-storetype", "PKCS12", "-keystore", $store, "-storepass:env", "UCLA3_KEY_PASSWORD", "-alias", "ucla3", "-keyalg", "RSA", "-keysize", "3072", "-validity", "10000", "-dname", "CN=UCLA 3")
    }

    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $store
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = "ucla3"
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = [IO.File]::ReadAllText($password).Trim()
    $env:UCLA3_MINIMUM_APK = $MinimumApk
    Invoke-Native $godotPath @("--headless", "--path", ".", "--import")
    Invoke-Native $godotPath @("--headless", "--path", ".", "--export-release", "Android", "build/android/ucla3.apk")
    Invoke-Native $godotPath @("--headless", "--path", ".", "--export-pack", "Android", "build/update/ucla_update.pck")
    Invoke-Native $godotPath @("--headless", "--path", ".", "-s", "tools/write_update_json.gd")
    Invoke-Native node @("tools/sign_update.cjs")
} catch {
    if ($BumpVersion) {
        [IO.File]::WriteAllText($presetPath, $originalPresetText)
        [IO.File]::WriteAllText($projectPath, $originalProjectText)
        Write-Warning "O build falhou; restaurei a versão anterior para uma nova tentativa não pular número."
    }
    throw
}

