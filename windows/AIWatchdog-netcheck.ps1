# AI Watchdog 네트워크 점검
# 텔레그램 서버에 여러 방식으로 접속해 보고 결과를 netcheck.txt 에 남깁니다.
# 봇 토큰은 쓰지 않습니다 (가짜 토큰으로 요청해서 "Unauthorized" 가 오면 정상 연결).

$out = Join-Path $PSScriptRoot 'netcheck.txt'
$lines = New-Object System.Collections.ArrayList
function Note([string]$text) { [void]$lines.Add($text); Write-Host $text }

Note ("AI Watchdog netcheck  " + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
Note ("Windows: " + [Environment]::OSVersion.VersionString + "   PowerShell: " + $PSVersionTable.PSVersion)
Note ""

# 1) DNS
try {
    $addrs = [System.Net.Dns]::GetHostAddresses('api.telegram.org') | ForEach-Object { $_.IPAddressToString }
    Note ("[DNS] api.telegram.org -> " + ($addrs -join ', '))
} catch { Note ("[DNS] failed: " + $_.Exception.Message) }

# 2) TCP 443
foreach ($fam in @('InterNetwork', 'InterNetworkV6')) {
    try {
        $ip = [System.Net.Dns]::GetHostAddresses('api.telegram.org') | Where-Object { $_.AddressFamily -eq $fam } | Select-Object -First 1
        if ($null -eq $ip) { Note "[TCP $fam] no address"; continue }
        $client = New-Object System.Net.Sockets.TcpClient($ip.AddressFamily)
        $task = $client.ConnectAsync($ip, 443)
        if ($task.Wait(6000) -and $client.Connected) { Note "[TCP $fam] $ip :443 connected" } else { Note "[TCP $fam] $ip :443 timeout" }
        $client.Close()
    } catch { Note ("[TCP $fam] failed: " + $_.Exception.InnerException.Message) }
}

# 3) proxy
try { Note ("[Proxy WinHTTP] " + ((netsh winhttp show proxy) -join ' ').Trim()) } catch {}
try {
    $ie = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -ErrorAction Stop
    Note ("[Proxy user] enabled=" + $ie.ProxyEnable + " server=" + $ie.ProxyServer + " autoconfig=" + $ie.AutoConfigURL)
} catch {}
Note ""

# 4) curl variants
$curl = Join-Path $env:SystemRoot 'System32\curl.exe'
if (Test-Path $curl) {
    Note ("[curl] " + ((& $curl --version) | Select-Object -First 1))
    $variants = [ordered]@{
        'default'              = @()
        'ipv4'                 = @('-4')
        'tls1.2'               = @('--tls-max', '1.2')
        'ipv4+tls1.2'          = @('-4', '--tls-max', '1.2')
        'no-revoke'            = @('--ssl-no-revoke')
        'ipv4+tls1.2+no-revoke'= @('-4', '--tls-max', '1.2', '--ssl-no-revoke')
        'http1.1'              = @('--http1.1')
    }
    foreach ($name in $variants.Keys) {
        $argsList = @('-sS', '--max-time', '12', '--connect-timeout', '6', '-o', 'NUL', '-w', 'http=%{http_code} connect=%{time_connect}s tls=%{time_appconnect}s total=%{time_total}s') + $variants[$name] + @('https://api.telegram.org/bot123:abc/getMe')
        $start = Get-Date
        $res = & $curl @argsList 2>&1
        Note ("[curl $name] exit=" + $LASTEXITCODE + "  " + (($res | ForEach-Object { "$_" }) -join ' '))
    }
    Note ""
    foreach ($site in @('https://www.google.com', 'https://ntfy.sh')) {
        $res = & $curl -sS --max-time 12 --connect-timeout 6 -o NUL -w 'http=%{http_code} tls=%{time_appconnect}s' $site 2>&1
        Note ("[curl compare $site] exit=" + $LASTEXITCODE + "  " + (($res | ForEach-Object { "$_" }) -join ' '))
    }
    Note ""
    Note "[curl verbose default]"
    $verbose = & $curl -v -sS --max-time 12 --connect-timeout 6 -o NUL 'https://api.telegram.org/bot123:abc/getMe' 2>&1
    foreach ($v in $verbose) { Note ("   " + "$v") }
} else { Note "[curl] not found" }
Note ""

# 5) .NET
foreach ($proto in @('Tls12', 'SystemDefault')) {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::$proto
        $req = [System.Net.WebRequest]::Create('https://api.telegram.org/bot123:abc/getMe')
        $req.Timeout = 12000
        $sw = [Diagnostics.Stopwatch]::StartNew()
        try { $resp = $req.GetResponse(); Note ("[.NET $proto] http=" + [int]$resp.StatusCode); $resp.Close() }
        catch [System.Net.WebException] {
            if ($_.Exception.Response) { Note ("[.NET $proto] http=" + [int]$_.Exception.Response.StatusCode + " (reachable) " + $sw.ElapsedMilliseconds + "ms") }
            else { Note ("[.NET $proto] " + $_.Exception.Status + ": " + $_.Exception.Message + " " + $sw.ElapsedMilliseconds + "ms") }
        }
    } catch { Note ("[.NET $proto] " + $_.Exception.Message) }
}

# 6) security software
try {
    $av = Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction Stop | ForEach-Object { $_.displayName }
    Note ("[Antivirus] " + ($av -join ', '))
} catch { Note "[Antivirus] unknown" }


# 7) 저장된 실제 설정으로 시험 (토큰은 결과에 남기지 않음)
Note ""
Note "==== Saved Telegram settings ===="
$cfgPath = Join-Path $env:APPDATA 'AIWatchdog.json'
$token = ''; $chat = ''
try {
    Add-Type -AssemblyName System.Security
    $cfg = Get-Content $cfgPath -Raw -Encoding UTF8 | ConvertFrom-Json
    Note ("[cfg] pushProvider=" + $cfg.pushProvider + " push=" + $cfg.push + " chatId=" + $cfg.tgChat)
    $stored = [string]$cfg.tgToken
    if ($stored.StartsWith('dpapi:')) {
        $raw = [System.Security.Cryptography.ProtectedData]::Unprotect([Convert]::FromBase64String($stored.Substring(6)), $null, 'CurrentUser')
        $token = [System.Text.Encoding]::UTF8.GetString($raw)
        Note "[cfg] token stored encrypted, decrypted OK"
    } else { $token = $stored; Note "[cfg] token stored as plain text" }
    $chat = [string]$cfg.tgChat
} catch { Note ("[cfg] could not read: " + $_.Exception.Message) }

function Mask([string]$text) { if ($token) { return $text.Replace($token, '<token>') } return $text }

if ($token) {
    $odd = @()
    foreach ($ch in $token.ToCharArray()) { if ($ch -notmatch '[A-Za-z0-9:_-]') { $odd += ('U+{0:X4}' -f [int]$ch) } }
    Note ("[token] length=" + $token.Length + " formatOK=" + ($token -match '^\d+:[A-Za-z0-9_-]{30,}$') + " unusualChars=" + ($(if ($odd.Count) { $odd -join ' ' } else { 'none' })))
    $clean = ($token -replace '[^A-Za-z0-9:_-]', '')
    foreach ($pair in @(@('as stored', $token), @('cleaned', $clean))) {
        $label = $pair[0]; $tk = $pair[1]
        $res = & $curl -sS -4 --max-time 12 --connect-timeout 6 -w '  http=%{http_code} total=%{time_total}s' ("https://api.telegram.org/bot$tk/getMe") 2>&1
        Note (Mask ("[getMe $label] exit=" + $LASTEXITCODE + "  " + (($res | ForEach-Object { "$_" }) -join ' ')))
    }
    $res = & $curl -sS -4 --max-time 12 --connect-timeout 6 -w '  http=%{http_code} total=%{time_total}s' ("https://api.telegram.org/bot$clean/getUpdates") 2>&1
    $txt = (($res | ForEach-Object { "$_" }) -join ' ')
    Note (Mask ("[getUpdates] exit=" + $LASTEXITCODE + "  length=" + $txt.Length + "  tail=" + $txt.Substring([Math]::Max(0, $txt.Length - 160))))
    if ($chat) {
        # 프로그램과 같은 방식: 화면 없는 프로세스 + 임시 파일로 POST
        $body = @{ chat_id = $chat; text = "AI Watchdog netcheck" } | ConvertTo-Json -Compress
        $tmp = Join-Path $env:TEMP ('aiw-netcheck-' + [guid]::NewGuid() + '.json')
        [System.IO.File]::WriteAllBytes($tmp, [System.Text.Encoding]::UTF8.GetBytes($body))
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $curl
        $psi.Arguments = '"-sS" "-4" "--max-time" "12" "--connect-timeout" "6" "-H" "Content-Type: application/json; charset=utf-8" "--data-binary" "@' + $tmp + '" "-w" "\n%{http_code}" "https://api.telegram.org/bot' + $clean + '/sendMessage"'
        $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
        $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
        $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
        $sw = [Diagnostics.Stopwatch]::StartNew()
        $proc = [System.Diagnostics.Process]::Start($psi)
        $errTask = $proc.StandardError.ReadToEndAsync()
        $o = $proc.StandardOutput.ReadToEnd(); $proc.WaitForExit()
        Note (Mask ("[sendMessage like app] exit=" + $proc.ExitCode + " " + $sw.ElapsedMilliseconds + "ms  out=" + ($o -replace '\s+', ' ') + "  err=" + ([string]$errTask.Result).Trim()))
        Remove-Item $tmp -Force -ErrorAction SilentlyContinue
    } else { Note "[sendMessage] skipped: no chat id saved" }
} else { Note "[token] none saved" }

$logPath = Join-Path $env:APPDATA 'AIWatchdog-push.log'
if (Test-Path $logPath) {
    Note ""
    Note "==== Last lines of AIWatchdog-push.log ===="
    foreach ($l in (Get-Content $logPath -Encoding UTF8 -Tail 15)) { Note ("   " + (Mask $l)) }
}

$lines | Set-Content -Path $out -Encoding UTF8
Write-Host ""
Write-Host "Saved: $out"
Write-Host "Press Enter to close."
[void](Read-Host)
