#Requires -Version 7.4
[CmdletBinding()]
param(
    [string]$LanAddress = '192.168.0.200',
    [string]$Godot = '',
    [ValidateRange(1024, 65535)][int]$ProxyPort = 8062,
    [ValidateRange(1024, 65535)][int]$MatchPort = 8063,
    [switch]$Restart,
    [switch]$ConfirmRestart
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$guard = $null
Push-Location -LiteralPath $repo
try {
    if ((Split-Path -Leaf $repo) -ne 'ucla35' -or (git branch --show-current) -ne 'UCLA-3.5') {
        throw 'Execute este launcher somente no checkout UCLA 3.5.'
    }
    if ($ProxyPort -eq $MatchPort -or $ProxyPort -in 8060,8061,8070,8071 -or $MatchPort -in 8060,8061,8070,8071) {
        throw 'Nao use as portas reservadas do UCLA 1, nem a mesma porta para os dois servidores.'
    }
    $ip = [Net.IPAddress]::Parse($LanAddress)
    if ($ip.AddressFamily -ne [Net.Sockets.AddressFamily]::InterNetwork) { throw 'Informe o IPv4 do PC.' }
    if (-not $Godot) {
        $Godot = (Get-Command Godot*console.exe -ErrorAction SilentlyContinue | Select-Object -First 1).Source
        if (-not $Godot) {
            $godotGlob = Join-Path $env:USERPROFILE 'AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*\Godot*console.exe'
            $Godot = (Get-ChildItem -Path $godotGlob -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
        }
        if (-not $Godot) { throw 'Godot console nao encontrado.' }
    }
    $node = (Get-Command node.exe).Source
    $runtime = Join-Path $repo 'build\online35'
    [IO.Directory]::CreateDirectory($runtime) | Out-Null
    [IO.File]::WriteAllText((Join-Path $runtime '.gdignore'), '')

    function Test-Port([int]$port) {
        $client = [Net.Sockets.TcpClient]::new()
        try {
            $task = $client.ConnectAsync('127.0.0.1', $port)
            return ($task.Wait(350) -and $client.Connected)
        } catch { return $false } finally { $client.Dispose() }
    }

    function Wait-Port([int]$port, [Diagnostics.Process]$process) {
        foreach ($i in 1..80) {
            if ($process.HasExited) { throw "Servidor parou antes de abrir a porta $port. Veja build/online35." }
            if (Test-Port $port) { return }
            Start-Sleep -Milliseconds 200
        }
        throw "Porta $port nao respondeu. Veja build/online35."
    }


    $journal = Join-Path $runtime "server-$ProxyPort-$MatchPort.json"
    $guard = [IO.File]::Open((Join-Path $runtime "launcher-$ProxyPort-$MatchPort.lock"), 'OpenOrCreate', 'ReadWrite', 'None')

    function Process-Receipt([int]$processId, [int]$port) {
        $w = Get-CimInstance Win32_Process -Filter "ProcessId=$processId"
        if ($null -eq $w -or [string]::IsNullOrWhiteSpace($w.CommandLine)) { throw "Nao deu para confirmar o processo da porta $port." }
        return @{pid=$processId; port=$port; since=('ticks:'+[string]$w.CreationDate.ToUniversalTime().Ticks); command=$w.CommandLine}
    }
    $occupied = @(@($ProxyPort,$MatchPort) | Where-Object { Test-Port $_ })
    $record = $null
    if (Test-Path -LiteralPath $journal) {
        $record = Get-Content -LiteralPath $journal -Raw | ConvertFrom-Json -AsHashtable
    }
    if ($occupied.Count -and (-not $Restart -or $null -eq $record -or $record.repo -cne $repo)) {
        throw 'Porta do 3.5 ocupada por servidor nao identificado. Nao encerrei nenhum processo.'
    }

    # Validate EVERY occupied port before stopping either verified process.
    foreach ($port in $occupied) {
        $saved = if ($port -eq $ProxyPort) { $record.proxy } else { $record.match }
        $listeners = @(Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue | Select-Object -ExpandProperty OwningProcess -Unique)
        if ($null -eq $saved -or $listeners.Count -ne 1 -or $listeners[0] -ne $saved.pid -or $saved.port -ne $port) {
            throw "Porta $port ocupada por outro processo. Nao encerrei nenhum processo."
        }
        $actual = Process-Receipt $saved.pid $port
        $pathNeedle = if ($port -eq $ProxyPort) { 'tools/serve_online35.js' } else { 'scripts/ucla35/online_server.gd' }
        if ($actual.since -cne $saved.since -or $actual.command -cne $saved.command -or -not $actual.command.Replace([char]92,[char]47).Contains($pathNeedle)) {
            throw "Nao consegui confirmar o servidor do 3.5 na porta $port. Nao encerrei nenhum processo."
        }
    }

    # Key and certificate belong to 3.5 only. Both stay out of Git and APK builds.
    $tlsDir = Join-Path $runtime 'tls'
    [IO.Directory]::CreateDirectory($tlsDir) | Out-Null
    $key = Join-Path $tlsDir 'key.pem'
    $cert = Join-Path $tlsDir 'cert.pem'
    $valid = $false
    if ((Test-Path -LiteralPath $key) -and (Test-Path -LiteralPath $cert)) {
        try {
            $existing = [Security.Cryptography.X509Certificates.X509Certificate2]::CreateFromPemFile($cert, $key)
            try {
                $valid = $existing.HasPrivateKey -and $existing.NotAfter -gt (Get-Date).AddDays(1) -and $existing.MatchesHostname($LanAddress)
            } finally { $existing.Dispose() }
        } catch { $valid = $false }
    }
    if (-not $valid) {
        $rsa = [Security.Cryptography.RSA]::Create(2048)
        try {
            $request = [Security.Cryptography.X509Certificates.CertificateRequest]::new('CN=UCLA 3.5 LAN',$rsa,[Security.Cryptography.HashAlgorithmName]::SHA256,[Security.Cryptography.RSASignaturePadding]::Pkcs1)
            $san = [Security.Cryptography.X509Certificates.SubjectAlternativeNameBuilder]::new()
            $san.AddIpAddress($ip)
            $san.AddIpAddress([Net.IPAddress]::Loopback)
            $san.AddDnsName('localhost')
            $request.CertificateExtensions.Add($san.Build())
            $now = [DateTimeOffset]::UtcNow
            $signed = $request.CreateSelfSigned($now.AddMinutes(-5),$now.AddDays(365))
            try {
                [IO.File]::WriteAllText($key,($rsa.ExportPkcs8PrivateKeyPem() + [Environment]::NewLine))
                [IO.File]::WriteAllText($cert,($signed.ExportCertificatePem() + [Environment]::NewLine))
            } finally { $signed.Dispose() }
        } finally { $rsa.Dispose() }
    }

    if ($occupied.Count -and $ConfirmRestart) {
        $answer = Read-Host 'Reiniciar o online do UCLA 3.5? Isso fecha as salas e partidas abertas do 3.5 (S/N)'
        if ($answer -notmatch '^(s|sim)$') {
            Write-Host 'Cancelado. Nenhum servidor foi encerrado.'
            return
        }
    }
    foreach ($port in $occupied) {
        $saved = if ($port -eq $ProxyPort) { $record.proxy } else { $record.match }
        $process = Get-Process -Id $saved.pid -ErrorAction Stop
        $actual = Process-Receipt $saved.pid $port
        if ($actual.since -cne $saved.since -or $actual.command -cne $saved.command) { throw 'A identidade do processo mudou.' }
        $process | Stop-Process -ErrorAction Stop
        if (-not $process.WaitForExit(5000)) { throw "O servidor nao encerrou na porta $port." }
    }
    $match = $null
    $proxy = $null
    try {
        $match = Start-Process -FilePath $Godot -ArgumentList @('--headless','--path',('"' + $repo + '"'),'--script','scripts/ucla35/online_server.gd','--',"$MatchPort") -WorkingDirectory $repo -WindowStyle Hidden -RedirectStandardOutput (Join-Path $runtime "match-$ProxyPort-$MatchPort.stdout.log") -RedirectStandardError (Join-Path $runtime "match-$ProxyPort-$MatchPort.stderr.log") -PassThru
        Wait-Port $MatchPort $match
        $env:UCLA35_TLS_KEY = $key
        $env:UCLA35_TLS_CERT = $cert
        $env:UCLA35_MATCH_PORT = "$MatchPort"
        $proxy = Start-Process -FilePath $node -ArgumentList @(('"'+(Join-Path $repo 'tools/serve_online35.js')+'"'),"$ProxyPort") -WorkingDirectory $repo -WindowStyle Hidden -RedirectStandardOutput (Join-Path $runtime "proxy-$ProxyPort-$MatchPort.stdout.log") -RedirectStandardError (Join-Path $runtime "proxy-$ProxyPort-$MatchPort.stderr.log") -PassThru
        Wait-Port $ProxyPort $proxy
        $health = Invoke-WebRequest -Uri ("https://127.0.0.1:" + $ProxyPort + "/health35") -SkipCertificateCheck -TimeoutSec 5
        if ($health.StatusCode -ne 200) { throw 'O proxy do 3.5 nao confirmou acesso ao servidor de partidas.' }
        function Listener-Receipt([int]$port,[Diagnostics.Process]$starter,[string]$scriptName) {
            $listeners = @(Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction Stop | Select-Object -ExpandProperty OwningProcess -Unique)
            if ($listeners.Count -ne 1) { throw "Proprietario da porta $port ambiguo." }
            $actual = Get-CimInstance Win32_Process -Filter "ProcessId=$($listeners[0])"
            if ($null -eq $actual -or ($actual.ProcessId -ne $starter.Id -and $actual.ParentProcessId -ne $starter.Id) -or -not $actual.CommandLine.Replace([char]92,[char]47).Contains($scriptName)) {
                throw "A porta $port nao pertence ao servidor recem-iniciado."
            }
            return Process-Receipt $actual.ProcessId $port
        }
        $state = @{repo=$repo; match=(Listener-Receipt $MatchPort $match 'scripts/ucla35/online_server.gd'); proxy=(Listener-Receipt $ProxyPort $proxy 'tools/serve_online35.js')}
        $nextJournal = $journal + '.new'
        [IO.File]::WriteAllText($nextJournal, ($state | ConvertTo-Json -Depth 4))
        Move-Item -LiteralPath $nextJournal -Destination $journal -Force
        $uri = "wss://$($LanAddress):$ProxyPort/ws35"
        Write-Host "UCLA 3.5 online: $uri (partidas PID $($match.Id), proxy PID $($proxy.Id))."
    } catch {
        if ($proxy -and -not $proxy.HasExited) { Stop-Process -Id $proxy.Id }
        if ($match -and -not $match.HasExited) { Stop-Process -Id $match.Id }
        throw
    }
} finally { if ($guard) { $guard.Dispose() }; Pop-Location }
