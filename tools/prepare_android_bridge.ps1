param([Parameter(Mandatory=$true)][string]$Godot)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$versionOutput = & $Godot --version
$version = [regex]::Match(($versionOutput -join ' '), '\d+\.\d+\.\d+\.stable').Value
if (-not $version) { throw 'Versao estavel do Godot nao detectada.' }
$source = Join-Path $env:APPDATA "Godot\export_templates\$version\android_source.zip"
$root = Join-Path $project 'android'
$target = Join-Path $root 'build'
$versionPath = Join-Path $root '.build_version'
[IO.Directory]::CreateDirectory($root) | Out-Null
if (-not (Test-Path -LiteralPath (Join-Path $target 'build.gradle'))) {
    if (-not (Test-Path -LiteralPath $source)) { throw "Instale os templates Android do Godot $version." }
    Expand-Archive -LiteralPath $source -DestinationPath $target
    [IO.File]::WriteAllText($versionPath, $version + [Environment]::NewLine)
}
if (-not (Test-Path -LiteralPath $versionPath) -or ([IO.File]::ReadAllText($versionPath)).Trim() -ne $version) {
    throw "O template Gradle existente nao corresponde ao Godot $version."
}
[IO.File]::WriteAllText((Join-Path $target '.gdignore'), '')
$dest = Join-Path $target 'src\main\java\com\godot\game\UclaUpdater.java'
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'android\UclaUpdater.java') -Destination $dest -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'android\Ucla35OAuthCallbackActivity.java') -Destination (Join-Path $target 'src\main\java\com\godot\game\Ucla35OAuthCallbackActivity.java') -Force
$manifest = Join-Path $target 'src\main\AndroidManifest.xml'
[xml]$xml = Get-Content -LiteralPath $manifest -Raw
$ns = 'http://schemas.android.com/apk/res/android'
$pluginName = 'org.godotengine.plugin.v2.UclaUpdater'
$app = $xml.DocumentElement.SelectSingleNode('application')
# The local updater deliberately uses the 3.5-only HTTP listener on the home network.
[void]$app.SetAttribute('usesCleartextTraffic', $ns, 'true')
$updaterNodes = @($app.ChildNodes | Where-Object { $_ -is [System.Xml.XmlElement] -and $_.LocalName -eq 'meta-data' -and $_.GetAttribute('name',$ns) -eq $pluginName })
# Normalize an existing generated template as well as a fresh export.
for ($i = 1; $i -lt $updaterNodes.Count; $i++) {
    [void]$app.RemoveChild($updaterNodes[$i])
}
if ($updaterNodes.Count -eq 0) {
    $meta = $xml.CreateElement('meta-data')
    $name = $xml.CreateAttribute('android','name',$ns)
    $name.Value = $pluginName
    $value = $xml.CreateAttribute('android','value',$ns)
    $value.Value = 'com.godot.game.UclaUpdater'
    $meta.Attributes.Append($name) | Out-Null
    $meta.Attributes.Append($value) | Out-Null
    $app.AppendChild($meta) | Out-Null
}
$oauthClass = 'com.godot.game.Ucla35OAuthCallbackActivity'
if (-not ($app.ChildNodes | Where-Object { $_ -is [System.Xml.XmlElement] -and $_.LocalName -eq 'activity' -and $_.GetAttribute('name',$ns) -eq $oauthClass })) {
    $fragment = $xml.CreateDocumentFragment()
    $fragment.InnerXml = @'
<activity xmlns:android="http://schemas.android.com/apk/res/android" android:name="com.godot.game.Ucla35OAuthCallbackActivity" android:exported="true" android:noHistory="true" android:excludeFromRecents="true" android:theme="@android:style/Theme.NoDisplay">
  <intent-filter>
    <action android:name="android.intent.action.VIEW" />
    <category android:name="android.intent.category.DEFAULT" />
    <category android:name="android.intent.category.BROWSABLE" />
    <data android:scheme="com.csa.ucla35" android:host="auth" android:path="/callback" />
  </intent-filter>
</activity>
'@
    [void]$app.AppendChild($fragment)
}
$xml.Save($manifest)

# Do not keep a Gradle daemon holding the Godot console's output handles on Windows.
$properties = Join-Path $target 'gradle.properties'
$config = [IO.File]::ReadAllText($properties)
$config = [regex]::Replace($config, '(?m)^org\.gradle\.daemon\s*=.*\r?\n?', '')
[IO.File]::WriteAllText($properties, $config.TrimEnd() + [Environment]::NewLine + 'org.gradle.daemon=false' + [Environment]::NewLine)
# Keep Gradle outputs outside a synchronized project directory on Windows.
$gradle = Join-Path $target 'build.gradle'
$gradleText = [IO.File]::ReadAllText($gradle)
$marker = '// ucla-local-gradle-output'
if (-not $gradleText.Contains($marker)) {
    $anchor = "apply from: 'config.gradle'"
    if (-not $gradleText.Contains($anchor)) { throw 'Template Gradle inesperado; nao foi possivel configurar a pasta local de compilacao.' }
    $localOutput = @(
        $marker
        'def uclaLocalAppData = System.getenv("LOCALAPPDATA")'
        'if (uclaLocalAppData) {'
        '    def uclaProjectKey = java.security.MessageDigest.getInstance("SHA-256").digest(projectDir.absolutePath.getBytes("UTF-8")).encodeHex().toString().take(16)'
        '    layout.buildDirectory.set(new File(uclaLocalAppData, "UCLA/AndroidBuild/$uclaProjectKey"))'
        '}'
    ) -join [Environment]::NewLine
    [IO.File]::WriteAllText($gradle, $gradleText.Replace($anchor, $anchor + [Environment]::NewLine + $localOutput))
}
