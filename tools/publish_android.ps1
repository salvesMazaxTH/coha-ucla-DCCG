param([switch]$UseCurrentVersion, [switch]$StartServer, [switch]$ValidateOnly, [string]$DisplayVersion = "")
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
$godot = (Get-Command Godot*console.exe | Select-Object -First 1).Source
if (-not $godot) { throw 'Godot console nao encontrado.' }
& (Join-Path $PSScriptRoot 'prepare_android_bridge.ps1') -Godot $godot
$node = (Get-Command node.exe).Source
$sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { Join-Path $env:USERPROFILE 'AppData\Local\Android\Sdk' }
$tools = Get-ChildItem -LiteralPath (Join-Path $sdk 'build-tools') -Directory |
	Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } | Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
if (-not $tools) { throw 'Android SDK build-tools nao encontrado.' }
$aapt = Join-Path $tools.FullName 'aapt2.exe'
$signer = Join-Path $tools.FullName 'apksigner.bat'
$build = Join-Path (Get-Location).Path 'build\android'
[IO.Directory]::CreateDirectory($build) | Out-Null
$live = Join-Path $build 'ucla35.apk'
$bump = Join-Path $PSScriptRoot 'bump_version.ps1'
$package = 'com.csa.ucla35'
$port = 8071
if ($ValidateOnly -and $StartServer) { throw 'Validacao nao pode iniciar o servidor.' }
if ($DisplayVersion -and ($UseCurrentVersion -or $ValidateOnly)) { throw 'Nao combine DisplayVersion com UseCurrentVersion ou ValidateOnly.' }
if ($UseCurrentVersion -or $ValidateOnly) {
	& $bump -KeepNumber
} else {
	$currentPreset = Get-Content -LiteralPath 'export_presets.cfg' -Raw
	$currentCode = [int]([regex]::Match($currentPreset, '(?m)^version/code=(\d+)').Groups[1].Value)
	$pending = $false
	if (Test-Path -LiteralPath $live) {
		$liveMeta = & $aapt dump badging $live | Select-String '^package:' | Select-Object -First 1 -ExpandProperty Line
		$liveVersion = [regex]::Match([string]$liveMeta, "name='$([regex]::Escape($package))' versionCode='(\d+)'")
		$pending = $liveVersion.Success -and $currentCode -gt [int]$liveVersion.Groups[1].Value
	}
	if ($pending) {
		$currentLabel = [regex]::Match($currentPreset, '(?m)^version/name="([^"]*)"').Groups[1].Value
		if ($DisplayVersion -and $DisplayVersion -ne $currentLabel) { throw 'Ja existe uma versao pendente com outro nome; conclua essa compilacao primeiro.' }
		& $bump -KeepNumber
	} else {
		& $bump -DisplayVersion $DisplayVersion
	}
}
$preset = Get-Content -LiteralPath 'export_presets.cfg' -Raw
$code = [int]([regex]::Match($preset, '(?m)^version/code=(\d+)').Groups[1].Value)
if ($code -lt 1) { throw 'Version code invalido.' }
$versionName = [regex]::Match($preset, '(?m)^version/name="([^"]*)"').Groups[1].Value
if ($versionName -notmatch '^(0|[1-9][0-9]{0,3})\.(0|[1-9][0-9]?)$') { throw 'Versao publica Android invalida.' }
$stage = Join-Path $build ('ucla35-next-' + [Guid]::NewGuid().ToString('N') + '.apk')
function Invoke-GodotBuild([string]$Phase, [string[]]$Arguments) {
	$stdout = Join-Path $env:TEMP "ucla35-android-$Phase-$code.out.log"
	$stderr = Join-Path $env:TEMP "ucla35-android-$Phase-$code.err.log"
	# Keep native stderr out of the PowerShell 5.1 error stream until the process exits.
	$process = Start-Process -FilePath $godot -ArgumentList $Arguments -WorkingDirectory (Get-Location).Path -RedirectStandardOutput $stdout -RedirectStandardError $stderr -WindowStyle Hidden -PassThru -Wait
	if ($process.ExitCode -ne 0) {
		Get-Content -LiteralPath $stdout -Tail 60
		Get-Content -LiteralPath $stderr -Tail 30
		throw "Falha em $Phase (codigo $($process.ExitCode)). Logs: $stdout e $stderr"
	}
}
Write-Host '[1/3] Importando os recursos do projeto...'
Invoke-GodotBuild -Phase 'import' -Arguments @('--headless', '--path', '.', '--import')
Write-Host '[2/3] Gerando o APK Android...'
$signing = & (Join-Path $PSScriptRoot 'android\release_signing.ps1')
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $signing.Path
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $signing.Alias
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $signing.Password
try {
	Invoke-GodotBuild -Phase 'build' -Arguments @('--headless', '--path', '.', '--export-release', 'Android', ('"' + $stage + '"'))
} finally {
	Remove-Item Env:\GODOT_ANDROID_KEYSTORE_RELEASE_PATH,Env:\GODOT_ANDROID_KEYSTORE_RELEASE_USER,Env:\GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -ErrorAction SilentlyContinue
}
if (-not (Test-Path -LiteralPath $stage)) { throw "O Godot terminou sem gerar o APK: $stage" }
Write-Host '[3/3] Verificando a assinatura e publicando a atualizacao...'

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
$expected = "name='$([regex]::Escape($package))' versionCode='$code' versionName='$([regex]::Escape($versionName))'"
if ((Read-Metadata $stage) -notmatch $expected) { throw 'Pacote ou versao nao corresponde ao projeto.' }
$manifestTree = & $aapt dump xmltree $stage --file AndroidManifest.xml
if (-not ($manifestTree -match 'android.permission.REQUEST_INSTALL_PACKAGES')) { throw 'O APK nao declara a permissao da atualizacao interna.' }
if (@($manifestTree -match 'org.godotengine.plugin.v2.UclaUpdater').Count -ne 1) { throw 'O APK nao registrou o instalador nativo do UCLA.' }
if (-not ($manifestTree -match 'androidx.core.content.FileProvider')) { throw 'O APK nao tem o provedor privado de arquivos do Android.' }
if (@($manifestTree -match 'com.godot.game.Ucla35OAuthCallbackActivity').Count -ne 1 -or -not ($manifestTree -match 'scheme.*com.csa.ucla35')) { throw 'O APK nao declara o retorno OAuth exclusivo do UCLA 3.5.' }
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [IO.Compression.ZipFile]::OpenRead($stage)
try {
	if ($archive.GetEntry('assets/data/ucla35/prebuilts.json') -eq $null) { throw 'O APK nao inclui os decks do UCLA 3.5.' }
	$private = @($archive.Entries | Where-Object { $_.FullName -match '^assets/(build|tools|supabase)/|\.(p12|dpapi|pem|key)$' })
	if ($private.Count) { throw 'O APK contem arquivos de build ou material privado inesperado.' }
} finally {
	$archive.Dispose()
}
$signature = Signing-Fingerprint $stage
if ($ValidateOnly) {
	Write-Host "APK de validacao $versionName assinado: $stage"
	return
}
if (Test-Path -LiteralPath $live) {
	$prior = Read-Metadata $live
	if ($prior -notmatch "name='$([regex]::Escape($package))' versionCode='(\d+)'" -or [int]$Matches[1] -ge $code) {
		throw 'O APK a publicar precisa ser uma versao mais nova do mesmo pacote.'
	}
	if ((Signing-Fingerprint $live) -ne $signature) { throw 'A assinatura mudou; o Android nao atualizaria por cima.' }
	$backup = Join-Path $build ('ucla35-before-' + $versionName + '-' + [Guid]::NewGuid().ToString('N') + '.apk')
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
$env:UCLA35_APK_DIR = $build
& $node tools/serve_apk.js --manifest $code $versionName
if ($LASTEXITCODE) { throw 'O APK saiu, mas faltaram os dados da atualizacao interna.' }

if ($StartServer) {
	$servers = @(Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue)
	if (-not $servers.Count) {
		Start-Process -FilePath $node -ArgumentList @('tools/serve_apk.js',"$port") -WorkingDirectory (Get-Location).Path -WindowStyle Hidden
	}
	$expectedHash = (Get-FileHash -LiteralPath $live -Algorithm SHA256).Hash
	$internal = $null
	for ($i = 0; $i -lt 15 -and $null -eq $internal; $i++) {
		try {
			$internal = Invoke-RestMethod -Uri "http://127.0.0.1:$port/update.json" -TimeoutSec 2 -ErrorAction Stop
		} catch {
			Start-Sleep -Milliseconds 200
		}
	}
	if ($internal.package -ne $package -or $internal.version_code -ne $code -or $internal.sha256 -ne $expectedHash -or ($internal.display_version -ne $versionName -and $internal.version -ne $versionName)) {
		throw "O servidor na porta $port nao confirmou o novo APK do UCLA 3.5."
	}
}
Write-Host "UCLA 3.5 $versionName publicado. No celular use Atualizar jogo; primeira instalacao: http://<IP do PC>:$port/"
