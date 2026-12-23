# 윈도우 앱의 판정 규칙 시험. 앱 파일에서 함수와 C# 코드를 그대로 꺼내 가상 시계로 돌림.
#   powershell -File windows\test\logic.test.ps1      (맥판 mac/test/logic.test.mjs 와 짝)
$src = Join-Path $PSScriptRoot '..\AIWatchdog.ps1'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$script:fail = 0; $script:pass = 0
function Check([string]$name, $got, $want) {
    if ("$got" -eq "$want") { $script:pass++; "ok   $name" | Out-Host } else { $script:fail++; "FAIL $name : $got (기대: $want)" | Out-Host }
}
"PowerShell $($PSVersionTable.PSVersion)"

$errs = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($src, [ref]$null, [ref]$errs)
Check '구문 오류 없음' $errs.Count 0
$bytes = [IO.File]::ReadAllBytes($src)
Check 'UTF-8 BOM' "$($bytes[0]) $($bytes[1]) $($bytes[2])" '239 187 191'
$txt = [IO.File]::ReadAllText($src)
# [math]::Max(0, 소수) 는 정수로 반올림됨 (0.36 초 → 0). 소수에는 0.0 을 써야 함
$bad = [regex]::Matches($txt, '\[math\]::Max\(0, [^\r\n]*') | Where-Object { $_.Value -notlike '*script:remain)*' }
Check 'Max(0, 소수) 없음' @($bad).Count 0

# ---- 앱의 함수 가져오기
$want = 'Get-NetIdleSeconds','Test-NetBusy','Test-QuietTime','Test-ForceAwake','Get-Enabled','Get-TState','Get-IdleSeconds','Split-Names','Test-LogEnded',
        'Get-LogWorking','Update-Signals','Test-AiWorking','Get-UseIdle','Update-Use','Update-Hold','Update-Auto','Update-Away','Reset-Deadline','Get-DeadlineOcc',
        'Update-Deadline','Update-Lock','Update-Session','Start-Pending','Cancel-Pending','Update-Pending','Show-FinishNotice'
$found = @()
foreach ($f in $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)) {
    if ($want -contains $f.Name) { $found += $f.Name
        # 소리·아이콘은 뺌
        . ([scriptblock]::Create($f.Extent.Text.Replace('[System.Media.SystemSounds]::Exclamation.Play()', '').Replace('[System.Windows.Forms.ToolTipIcon]::Info', '1')))
    }
}
Check '앱에서 함수를 모두 찾음' (@($want | Where-Object { $found -notcontains $_ }) -join ',') ''

# ---- 앱의 C# (프로세스 트리·평균 계산은 그대로, 사용량 읽기만 시험값)
$a = $txt.IndexOf('// 감시 대상 프로그램 하나의 측정값'); $b = $txt.IndexOf('// AI 대화 기록 감시 (맥판')
$cs = 'using System;using System.Collections.Generic;using System.Runtime.InteropServices;namespace AIWatchdog{' + $txt.Substring($a, $b - $a) + @'
public class LogEntry { public double T; public string Type = "", Sub = "", Stop = ""; public bool Tool; }
public static class AiLogs { public static LogEntry[] L = new LogEntry[0]; public static bool Has(string k) { return true; } public static LogEntry[] Snapshot(string k) { return L; } }
public static class Native {
    public static double Idle; public static bool Media;
    public static double IdleMillis() { return Idle * 1000; } public static bool DisplayRequired() { return Media; }
    public static uint SetThreadExecutionState(uint f) { return 0; } public static bool LockWorkStation() { return true; }
}
}
'@
$cs = $cs.Replace('public static void Take() {', @'
public static Dictionary<int, double> Fake = new Dictionary<int, double>();
    public static void Put(int p, int pp, string n, double c) { name[p] = n; parent[p] = pp; Fake[p] = c; List<int> l; if (!kids.TryGetValue(pp, out l)) { l = new List<int>(); kids[pp] = l; } l.Add(p); }
    public static void Clear() { name.Clear(); parent.Clear(); kids.Clear(); usage.Clear(); Fake.Clear(); }
    public static void Take() { }
    static void RealTake() {
'@).Replace('static double[] Usage(int pid) {', 'static double[] Usage(int pid) { double f; Fake.TryGetValue(pid, out f); return new double[] { f, 1e8 }; } static double[] RealUsage(int pid) {')
Add-Type -TypeDefinition $cs -IgnoreWarnings

# ---- 화면·전원 대신
$LOG_FRESH = 10; $LOG_REQUEST = 900; $LOG_TOOL = 1800; $LOG_OTHER = 120; $ES_HOLD = 0; $ES_HOLD_DISPLAY = 0; $ES_RELEASE = 0
$helperNames = @('conhost', 'crashpad_handler', 'werfault', 'openconsole'); $shellNames = @('cmd', 'powershell', 'pwsh', 'bash', 'sh', 'wsl', 'git-bash')
function Get-Date { $script:simNow }
function Render {}; function Set-Pace {}; function Show-View($v) {}; function Show-Window {}; function Read-GpuByPid { @{} }
function T($k) { $k }; function Get-ActPhrase($a) { "$a" }; function Get-Subject($p) { "$p" }; function Format-Duration($s) { "$s" }
function Send-Push { $script:pushes++; $true }
function Add-SessionLog($b, $e, $s, $p) {}
function Update-AgentRows($e, $n) { $script:activeLabels = @('AI') }
function Invoke-Action($a) { $script:events += "실행$a@$([math]::Floor(($script:simNow - $script:t0).TotalMinutes))"; $script:stop = $true }

# $world: 시각(초) → @{ idle; cpu; procs = (pid, 부모, 이름, CPU%)...; logs = (시각, 종류, 하위, 도구)...; media; net }
# 돌려주는 값: "예고 이유@분", "취소@분", "실행 번호@분" 을 이은 글. 작업 중이던 초는 $script:worked
function Sim($opt, $target, $min, $world, $start = '2026-12-23 20:00:00') {
    $script:simNow = [datetime]$start; $script:t0 = $script:simNow; $script:stop = $false; $script:events = @(); $script:pushes = 0; $script:balloons = 0; $script:worked = 0; $script:restart = $false
    $u = @{}
    foreach ($k in 'SwAwake', 'SwNet', 'SwIdle', 'SwDeadlineWait', 'SwNotify') { $u[$k] = @{ IsChecked = $true } }
    foreach ($k in 'SwAuto', 'SwDisplay', 'SwGpu', 'SwMeters', 'SwDeadline', 'SwQuiet', 'SwLock', 'SwLockScreen') { $u[$k] = @{ IsChecked = $false } }
    foreach ($k in $opt.Keys) { $u[$k].IsChecked = $opt[$k] }
    $u.BtnCancel = [pscustomobject]@{} | Add-Member -PassThru ScriptMethod Focus { $true }
    $script:ui = $u; $script:window = [pscustomobject]@{ IsVisible = $false; Topmost = $false }
    $script:trayIcon = [pscustomobject]@{} | Add-Member -PassThru ScriptMethod ShowBalloonTip { $script:balloons++ }
    $mv = [datetime]::MinValue
    $script:targets = @($target); $script:tstate = @{}; $script:lastCpu = $mv; $script:lastLocal = $mv; $script:lastNet = $mv; $script:workStart = $simNow
    $script:running = $false; $script:holding = $false; $script:armed = $false; $script:pending = 0; $script:pendingWhy = ''; $script:forceUntil = $mv; $script:wasWorking = $false
    $script:sessionLabels = New-Object 'System.Collections.Generic.HashSet[string]'
    $script:deadlineFired = $mv; $script:deadlineSince = $simNow; $script:lastMedia = $mv; $script:lastCpuBusy = $mv; $script:busyPct = 0.0; $script:lastUse = $simNow
    $script:idleMin = 10; $script:cpuTh = 5; $script:graceSec = 120; $script:action = 2; $script:awayMin = 30; $script:awayAction = 2
    $script:deadlineMin = 120; $script:deadlineAction = 3; $script:quietFrom = 540; $script:quietTo = 1080; $script:lockMin = 5; $script:lockedThisAway = $false
    $acc = @{}; $last = 0; $t = 0
    while ($t -lt $min * 60 -and -not $script:stop) {
        $x = & $world $t
        if ($x.sleepTo) { $t = $x.sleepTo; $x = & $world $t; $last = $t }
        $script:simNow = $t0.AddSeconds($t)
        [AIWatchdog.Native]::Idle = $x.idle; [AIWatchdog.Native]::Media = [bool]$x.media; $script:cpuNow = $x.cpu
        if ($x.net) { $script:lastNet = $script:simNow }
        $n0 = ([DateTimeOffset]$t0).ToUnixTimeMilliseconds() / 1000.0
        [AIWatchdog.AiLogs]::L = [AIWatchdog.LogEntry[]]@($x.logs | Where-Object { $_ } | ForEach-Object { $l = New-Object AIWatchdog.LogEntry; $l.T = $n0 + $_[0]; $l.Type = $_[1]; $l.Sub = $_[2]; $l.Tool = $_[3]; $l })
        [AIWatchdog.Procs]::Clear()
        foreach ($p in $x.procs) { $acc[$p[0]] = [double]$acc[$p[0]] + $p[3] / 100 * ($t - $last); [AIWatchdog.Procs]::Put($p[0], $p[1], $p[2], $acc[$p[0]]) }
        $step = $t - $last; $last = $t
        $before = $script:pending
        Update-Signals; Update-Hold; Update-Use; Update-Session; Update-Auto; Update-Away; Update-Deadline; Update-Lock; Update-Pending
        if (Test-AiWorking) { $script:worked += $step }
        $at = [math]::Floor($t / 60)
        if (-not $before -and $script:pending) { $script:events += "$($script:pendingWhy)@$at" }
        if ($before -and -not $script:pending -and -not $script:stop) { $script:events += "취소@$at" }
        $t += $(if ($script:pending) { 1 } else { 5 })
    }
    return ($script:events -join ' ')
}
$claude = @{ id = 'claude'; label = 'Claude'; names = 'claude'; mode = 'cpu'; logs = 'claude'; enabled = $true }
$codex  = @{ id = 'codex';  label = 'Codex';  names = 'codex';  mode = 'cpu'; logs = 'codex';  enabled = $true }
$cursor = @{ id = 'cursor'; label = 'Cursor'; names = 'Cursor'; mode = 'cpu'; enabled = $true }
$claudeProc = @(, @(10, 1, 'claude', 0.5)); $codexProc = @(, @(20, 1, 'codex', 0.5))
$script:end = 0
function Log($t) { if ($t -lt $script:end) { return , @(, @(($t - 2), 'assistant', '', $true)) } ; return , @(, @($script:end, 'system', 'turn_duration', $false)) }

$script:end = 600
Check '작업이 끝나고 10분 뒤 자동 실행' (Sim @{ SwAuto = $true } $claude 60 { param($t) @{ idle = $t; cpu = 5; procs = $claudeProc; logs = (Log $t) } }) 'auto@21 실행2@22'
Check '사람이 쓰는 중이면 실행 안 함' (Sim @{ SwAuto = $true } $claude 60 { param($t) @{ idle = $t % 20; cpu = 5; procs = $claudeProc; logs = (Log $t) } }) ''
$r = Sim @{ SwAuto = $true } $claude 30 { param($t) if ($script:pending) { $script:restart = $true }; @{ idle = $t; cpu = 5; procs = $claudeProc; logs = $(if ($script:restart) { @(, @(($t - 1), 'assistant', '', $true)) } else { Log $t }) } }
Check '예고 중에 AI 가 다시 일하면 취소' $r 'auto@21 취소@21'
$r = Sim @{ SwAuto = $true } $codex 40 { param($t) @{ idle = $t; cpu = 5; procs = $codexProc; logs = @(, $(if ($t -lt 720) { @(0, 'response_item', 'function_call', $true) } else { @(720, 'event_msg', 'task_complete', $false) })) } }
Check 'Codex 의 12분짜리 명령을 끝까지 작업으로 봄' $r 'auto@23 실행2@24'
$script:end = 7200
Check '자리 비움은 AI 작업이 끝난 때부터 30분' (Sim @{} $claude 180 { param($t) @{ idle = $t; cpu = 5; procs = $claudeProc; logs = (Log $t) } }) 'away@149 실행2@150'
Check '자리 비움은 다운로드가 끝난 때부터 30분' (Sim @{} $claude 120 { param($t) @{ idle = $t; cpu = 5; procs = $claudeProc; net = ($t -le 3600) } }) 'away@90 실행2@90'
Check '영상·화상회의 중에는 쓰는 중으로 봄' (Sim @{} $claude 120 { param($t) @{ idle = $t; cpu = 9; procs = $claudeProc; media = ($t -le 3600) } }) 'away@90 실행2@90'
Check '렌더링 중 CPU 가 한 번 내려가도 안 잠듦' (Sim @{} $claude 60 { param($t) @{ idle = $t; cpu = $(if ($t -ge 2400 -and $t -lt 2410) { 20 } else { 90 }); procs = $claudeProc } }) ''
Check '매일 끄기: 새벽 5시에 켜면 지난 2시 것은 넘어감' (Sim @{ SwDeadline = $true; SwIdle = $false } $claude 60 { param($t) @{ idle = $t; cpu = 5; procs = $claudeProc } } '2026-12-24 05:00:00') ''
Check '매일 끄기: 켜져 있으면 2시에 종료' (Sim @{ SwDeadline = $true; SwIdle = $false } $claude 60 { param($t) @{ idle = $t; cpu = 5; procs = $claudeProc } } '2026-12-24 01:30:00') 'deadline@30 실행3@31'
$r = Sim @{ SwDeadline = $true; SwIdle = $false } $claude 300 { param($t) if ($t -eq 600) { @{ sleepTo = 14400 } } else { @{ idle = $t; cpu = 5; procs = $claudeProc } } } '2026-12-24 01:00:00'
Check '매일 끄기: 잠들었다가 5시에 깨도 넘어감' $r ''

# ---- 가벼운 작업·쉬는 프로그램 구분
$r = Sim @{} $cursor 20 { param($t) @{ idle = $t % 20; cpu = 5; procs = @(, @(30, 1, 'cursor', $(if ($t -lt 600) { 8 } else { 0.2 }))) } }
Check 'Cursor 가 8% 로 10분 일하면 작업으로 봄 (기준 5%)' ($script:worked -gt 540 -and $script:worked -lt 800) $true
[void](Sim @{} $cursor 20 { param($t) @{ idle = $t % 20; cpu = 5; procs = @(1..12 | ForEach-Object { , @((30 + $_), 1, 'cursor', 0.6) }) } })
Check '쉬는 Cursor 프로세스 12개를 더해 작업으로 보지 않음' $script:worked 0
[void](Sim @{} $claude 20 { param($t) @{ idle = $t % 20; cpu = 5; procs = @(@(10, 1, 'claude', 0.5), @(11, 10, 'cmd', 0), @(12, 11, 'node', 1.5)) } })
Check 'cmd /c npx 로 띄운 MCP 서버는 작업이 아님' $script:worked 0
[void](Sim @{} $claude 20 { param($t) @{ idle = $t % 20; cpu = 5; procs = @(@(10, 1, 'claude', 0.5), @(11, 10, 'bash', 0), @(12, 11, 'node', 6)) } })
Check 'Claude 가 bash 로 실행한 명령은 작업' ($script:worked -gt 1100) $true

# ---- 끝남 알림
$script:end = 600
[void](Sim @{ SwNotify = $false } $claude 20 { param($t) @{ idle = $t % 20; cpu = 5; procs = $claudeProc; logs = (Log $t) } })
Check 'PC 알림을 꺼도 휴대폰 알림은 보냄' "$($script:balloons) $($script:pushes)" '0 1'
[void](Sim @{} $claude 20 { param($t) @{ idle = $t % 20; cpu = 5; procs = $claudeProc; logs = (Log $t) } })
Check 'PC 알림이 켜져 있으면 둘 다' "$($script:balloons) $($script:pushes)" '1 1'

# ---- 감시 대상 목록에 대화 기록 종류가 붙는지 (빠지면 기록 판정이 통째로 꺼짐)
$load = @($ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.ForEachStatementAst] -and $n.Condition.Extent.Text -eq '$presets' -and $n.Extent.Text -like '*targets.Add*' }, $true))[0]
function Get-PresetLabel($i) { $i }
$presets = @(@{ id = 'claude'; names = 'claude'; mode = 'cpu'; logs = 'claude' }, @{ id = 'codex'; names = 'codex'; mode = 'cpu'; logs = 'codex' })
$saved = @{ claude = @{ id = 'claude'; mode = 'cpu'; enabled = $true; preset = $true } }; $fresh = $false
$script:targets = New-Object System.Collections.ArrayList
. ([scriptblock]::Create($load.Extent.Text))
Check '저장된 대상·새 대상 모두 기록으로 판정' (@($script:targets | ForEach-Object { $_.logs }) -join ' ') 'claude codex'

# ---- 진짜 윈도우 기능 (윈도우에서만): 앱의 C# 전체를 다른 프로세스에서 그대로 컴파일해 봄
if ($env:OS -eq 'Windows_NT') {
    foreach ($line in @(& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'native.ps1'))) {
        if ($line -match '^(.*)=(True|False)$') { Check $Matches[1] $Matches[2] 'True' } else { $line }
    }
    Check 'native.ps1 이 끝까지 돌았음' $LASTEXITCODE 0
}
"`n$($script:pass) 통과, $($script:fail) 실패"
exit ([int]($script:fail -gt 0))
