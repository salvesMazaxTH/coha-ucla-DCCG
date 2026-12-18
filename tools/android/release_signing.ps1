$ErrorActionPreference = 'Stop'
# Private signing material stays outside Git, OneDrive and the APK export tree.
$root = Join-Path $env:USERPROFILE 'AppData\Local\UCLA35\signing'
$key = Join-Path $root 'ucla35.p12'
$protectedPass = Join-Path $root 'ucla35.dpapi'
$keyAlias = 'ucla35-android'
$hasKey = Test-Path -LiteralPath $key
$hasPassword = Test-Path -LiteralPath $protectedPass
if ($hasKey -ne $hasPassword) { throw 'Identidade de assinatura UCLA 3.5 incompleta. Restaure o material original; nao crie uma nova chave.' }
if (-not $hasKey) {
    if (Test-Path -LiteralPath 'build/android/ucla35.apk') { throw 'APK anterior existe, mas a chave de assinatura sumiu. Restaure a chave original.' }
    [IO.Directory]::CreateDirectory($root) | Out-Null
    $bytes = New-Object byte[] 32
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
    $password = [Convert]::ToBase64String($bytes)
    $keytool = (Get-Command keytool.exe).Source
    $env:UCLA35_NEW_ANDROID_KEY_PASSWORD = $password
    try {
        $pendingKey = Join-Path $root ('pending-' + [Guid]::NewGuid().ToString('N') + '.p12')
        $keyLog = Join-Path $root 'keytool.log'
        $args = @('-genkeypair','-keystore',('"' + $pendingKey + '"'),'-storetype','PKCS12','-alias',$keyAlias,'-keyalg','RSA','-keysize','3072','-validity','10000','-dname','"CN=UCLA 3.5 Android"','-storepass:env','UCLA35_NEW_ANDROID_KEY_PASSWORD')
        $keyProcess = Start-Process -FilePath $keytool -ArgumentList $args -WindowStyle Hidden -RedirectStandardError $keyLog -PassThru -Wait
        if ($keyProcess.ExitCode -ne 0) { throw 'Nao foi possivel criar a chave Android do UCLA 3.5.' }
        $secret = ConvertTo-SecureString $password -AsPlainText -Force
        [IO.File]::WriteAllText($protectedPass, (ConvertFrom-SecureString $secret))
        [IO.File]::Move($pendingKey, $key)
    } finally {
        Remove-Item Env:\UCLA35_NEW_ANDROID_KEY_PASSWORD -ErrorAction SilentlyContinue
    }
} else {
    $secret = ConvertTo-SecureString ([IO.File]::ReadAllText($protectedPass))
    $password = [Net.NetworkCredential]::new('', $secret).Password
}
[pscustomobject]@{ Path = $key; Alias = $keyAlias; Password = $password }
