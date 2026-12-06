param([switch]$UseCurrentVersion, [switch]$StartServer)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
$godot = (Get-Command Godot*console.exe | Select-Object -First 1).Source
if (-not $godot) { throw 'Godot console nao encontrado.' }
& (Join-Path $PSScriptRoot 'prepare_android_bridge.ps1') -Godot $godot
$node = (Get-Command node.exe).Source
$sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
$tools = Get-ChildItem -LiteralPath (Join-Path $sdk 'build-tools') -Directory |
	Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } | Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
if (-not $tools) { throw 'Android SDK build-tools nao encontrado.' }
$aapt = Join-Path $tools.FullName 'aapt2.exe'
$signer = Join-Path $tools.FullName 'apksigner.bat'
$build = Join-Path (Get-Location).Path 'build\android'
[IO.Directory]::CreateDirectory($build) | Out-Null
$live = Join-Path $build 'csa.apk'
if (-not $UseCurrentVersion) { & (Join-Path $PSScriptRoot 'bump_version.ps1') }
$preset = Get-Content -LiteralPath 'export_presets.cfg' -Raw
$code = [int]([regex]::Match($preset, '(?m)^version/code=(\d+)').Groups[1].Value)
if ($code -lt 1) { throw 'Version code invalido.' }
$stage = Join-Path $build ('ucla-next-' + [Guid]::NewGuid().ToString('N') + '.apk')
$log = Join-Path $env:TEMP ('ucla-android-export-' + $code + '.log')
& $godot --headless --path . --import *> $log
if ($LASTEXITCODE) { Get-Content -LiteralPath $log -Tail 20; throw 'A importacao falhou.' }
& $godot --headless --path . --export-debug Android $stage *>> $log
if ($LASTEXITCODE -or -not (Test-Path -LiteralPath $stage)) { throw "Exportacao falhou. Veja o log: $log" }

function Read-Metadata($apk) {
	& $aapt dump badging $apk | Select-String '^package:' | Select-Object -First 1 -ExpandProperty Line
}
function Signing-Fingerprint($apk) {
	$certs = & $signer verify --print-certs $apk
	if ($LASTEXITCODE) { throw 'A assinatura Android nao e valida.' }
	$digests = $certs | Select-String '^Signer #\d+ certificate SHA-256 digest:' | ForEach-Object { ($_.Line -split ': ', 2)[1] }
	if (-not $digests) { throw 'O APK nao tem certificado verificavel.' }
	$digests -join ','
}
$package = 'com.csa.cardgame'
$expected = "name='$([regex]::Escape($package))' versionCode='$code' versionName='0\.$code'"
if ((Read-Metadata $stage) -notmatch $expected) { throw 'Pacote ou versao nao corresponde ao projeto.' }
$manifestTree = & $aapt dump xmltree $stage --file AndroidManifest.xml
if (-not ($manifestTree -match 'android.permission.REQUEST_INSTALL_PACKAGES')) { throw 'O APK nao declara a permissao da atualizacao interna.' }
if (-not ($manifestTree -match 'org.godotengine.plugin.v2.UclaUpdater')) { throw 'O APK nao registrou o instalador nativo do UCLA.' }
if (-not ($manifestTree -match 'androidx.core.content.FileProvider')) { throw 'O APK nao tem o provedor privado de arquivos do Android.' }
$signature = Signing-Fingerprint $stage
if (Test-Path -LiteralPath $live) {
	$prior = Read-Metadata $live
	if ($prior -notmatch "name='$([regex]::Escape($package))' versionCode='(\d+)'" -or [int]$Matches[1] -ge $code) {
		throw 'O APK a publicar precisa ser uma versao mais nova do mesmo pacote.'
	}
	if ((Signing-Fingerprint $live) -ne $signature) { throw 'A assinatura mudou; o Android nao atualizaria por cima.' }
	$backup = Join-Path $build ('csa-before-0.' + $code + '-' + [Guid]::NewGuid().ToString('N') + '.apk')
	[IO.File]::Replace($stage, $live, $backup)
	if ((Test-Path -LiteralPath ($stage + '.idsig')) -and (Test-Path -LiteralPath ($live + '.idsig'))) {
		[IO.File]::Replace($stage + '.idsig', $live + '.idsig', $backup + '.idsig')
	} elseif (Test-Path -LiteralPath ($stage + '.idsig')) {
		[IO.File]::Move($stage + '.idsig', $live + '.idsig')
	}
} else {
	[IO.File]::Move($stage, $live)
	if (Test-Path -LiteralPath ($stage + '.idsig')) { [IO.File]::Move($stage + '.idsig', $live + '.idsig') }
}
& $node tools/serve_apk.js --manifest $code
if ($LASTEXITCODE) { throw 'O APK saiu, mas faltaram os dados da atualizacao interna.' }

if ($StartServer) {
	$servers = @(Get-NetTCPConnection -LocalPort 8070 -State Listen -ErrorAction SilentlyContinue)
	if ($servers.Count) {
		$internal = & curl.exe -fsS --max-time 3 'http://127.0.0.1:8070/update.json' 2>$null
		if ($LASTEXITCODE -ne 0 -or $internal -notmatch ('"version_code":' + $code + '[,}]')) {
			throw 'A porta 8070 ja esta ocupada. Feche o servidor antigo do UCLA ou confirme qual servico usa a porta.'
		}
	} else {
		Start-Process -FilePath $node -ArgumentList @('tools/serve_apk.js','8070') -WorkingDirectory (Get-Location).Path -WindowStyle Hidden
	}
}
Write-Host "APK 0.$code publicado. No celular use Atualizar jogo; primeira instalacao: http://<IP do PC>:8070/"
