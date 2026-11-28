# 윈도우 앱의 "트레이에만 있는 상태" CPU 사용량을 잼 (GitHub 윈도우 서버에서 실행).
# 예전 판 = windows/AIWatchdog.ps1 이 처음 들어온 커밋의 파일, 새 판 = 지금 파일.
#   idle : 감시 대상(claude)이 꺼져 있음
#   busy : "claude.exe" 라는 이름의 프로세스가 CPU 를 쓰는 중
$ErrorActionPreference = 'Continue'
$sec = 120
$out = Join-Path $PWD 'bench-out'; New-Item -ItemType Directory -Force -Path $out | Out-Null
$first = (git log --diff-filter=A --format=%H -- windows/AIWatchdog.ps1 | Select-Object -Last 1)
$versions = @(
    @{ name = 'old'; src = $first },
    @{ name = 'new'; src = '' }
)
$cfgPath = Join-Path $env:APPDATA 'AIWatchdog.json'
$errLog = Join-Path $env:APPDATA 'AIWatchdog-error.log'

function Cpu([int]$id) { try { return (Get-Process -Id $id -ErrorAction Stop).TotalProcessorTime.TotalSeconds } catch { return $null } }

foreach ($v in $versions) {
    $dir = Join-Path $env:TEMP ('aw-' + $v.name); New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Copy-Item -Recurse -Force windows\lang (Join-Path $dir 'lang') -ErrorAction SilentlyContinue
    $ps1 = Join-Path $dir 'AIWatchdog.ps1'
    if ($v.src) {
        # 바이트 그대로 꺼냄 (UTF-8 BOM 유지)
        cmd /c "git show $($v.src):windows/AIWatchdog.ps1 > `"$ps1`""
    } else { Copy-Item windows\AIWatchdog.ps1 $ps1 }
    '{"version":5,"lang":"en","targets":[{"id":"claude","label":"Claude","names":"claude","mode":"cpu","enabled":true,"preset":true}],"auto":false,"away":false,"notify":false,"net":true,"meters":true}' |
        Set-Content -Path $cfgPath -Encoding UTF8
    Remove-Item $errLog -ErrorAction SilentlyContinue
    $p = Start-Process powershell -ArgumentList '-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-File', "`"$ps1`"", '-Tray' -PassThru
    Start-Sleep 40
    if ($p.HasExited) {
        "$($v.name) EXITED code=$($p.ExitCode)" | Tee-Object -Append (Join-Path $out 'summary.txt')
        if (Test-Path $errLog) { Get-Content $errLog | Tee-Object -Append (Join-Path $out 'summary.txt') }
        continue
    }
    foreach ($case in @('idle', 'busy')) {
        $fake = $null
        if ($case -eq 'busy') {
            Copy-Item "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" (Join-Path $env:TEMP 'claude.exe') -Force
            $fake = Start-Process (Join-Path $env:TEMP 'claude.exe') -ArgumentList '-NoProfile', '-Command', 'while ($true) { }' -PassThru -WindowStyle Hidden
            Start-Sleep 20
        }
        $c0 = Cpu $p.Id
        Start-Sleep $sec
        $c1 = Cpu $p.Id
        # 깨워 두기 요청이 있는지 (busy 에서는 AI 작업 중으로 보고 PC 를 깨워 둬야 함)
        $req = (powercfg /requests | Out-String) -replace '\s+', ' '
        "$($v.name) $case keep-awake request by powershell: $($req -match 'powershell')"
        if ($fake) { Stop-Process -Id $fake.Id -Force -ErrorAction SilentlyContinue }
        $line = '{0} {1} cpu_sec={2:0.000} window_sec={3} alive={4}' -f $v.name, $case, ($c1 - $c0), $sec, (-not $p.HasExited)
        $line | Tee-Object -Append (Join-Path $out 'summary.txt')
    }
    if (Test-Path $errLog) { "--- $($v.name) error log"; Get-Content $errLog } 
    Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
    Start-Sleep 3
}
'------ summary'; Get-Content (Join-Path $out 'summary.txt')
