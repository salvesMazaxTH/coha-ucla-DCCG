param([switch]$ExportOnly)

$ErrorActionPreference = 'Stop'
$projectPath = Split-Path -Parent $PSScriptRoot
$outputDir = Join-Path $projectPath 'build\windows'
$stagingDir = Join-Path $projectPath 'build\windows-update'
$logPath = Join-Path $projectPath 'build\windows-export.log'
$mutex = [System.Threading.Mutex]::new($false, 'Local\UCLA_Atualizacao_Exportacao')
$locked = $false

try {
    $locked = $mutex.WaitOne(0)
    if (-not $locked) { throw 'O UCLA já está sendo atualizado. Aguarde a outra janela terminar.' }

    $gameExe = Join-Path $outputDir 'UCLA.exe'
    $running = @(Get-Process -Name 'UCLA' -ErrorAction SilentlyContinue | Where-Object {
        try { $_.Path -eq $gameExe } catch { $false }
    })
    if ($running.Count -gt 0) { throw 'O UCLA já está aberto. Feche o jogo antes de atualizá-lo.' }

    $godotCandidates = @(
        (Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe'),
        (Join-Path $env:USERPROFILE 'tools\godot\Godot_v4.7.2-stable_win64_console.exe')
    )
    $godot = $godotCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if (-not $godot) { throw 'Não encontrei a Godot 4.7.2 para exportar o jogo.' }

    New-Item -ItemType Directory -Force -Path $stagingDir, $outputDir | Out-Null
    $stagedExe = Join-Path $stagingDir 'UCLA.exe'
    $stagedPack = Join-Path $stagingDir 'UCLA.pck'
    # A previous failed export must never be mistaken for the new one.
    Remove-Item -LiteralPath $stagedExe, $stagedPack -Force -ErrorAction SilentlyContinue
    Write-Host ''
    Write-Host 'Atualizando UCLA com as alterações do projeto. Aguarde...' -ForegroundColor Yellow
    Write-Host 'A janela fecha quando o jogo abrir.'
    & $godot --headless --path $projectPath --export-release Windows $stagedExe *> $logPath
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $stagedExe) -or -not (Test-Path -LiteralPath $stagedPack)) {
        throw "A exportação falhou. Detalhes em: $logPath"
    }

    Copy-Item -LiteralPath $stagedPack -Destination (Join-Path $outputDir 'UCLA.pck') -Force
    Copy-Item -LiteralPath $stagedExe -Destination $gameExe -Force
    if ($ExportOnly) {
        Write-Host 'Atualização concluída.' -ForegroundColor Green
    } else {
        Write-Host 'Atualização concluída. Abrindo o UCLA...' -ForegroundColor Green
        Start-Process -FilePath $gameExe -WorkingDirectory $outputDir
    }
} catch {
    Write-Host ''
    Write-Host "Não foi possível atualizar e abrir o UCLA: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host 'O jogo não foi aberto para evitar o uso de uma versão desatualizada.'
    Read-Host 'Pressione Enter para fechar'
    exit 1
} finally {
    if ($locked) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}
