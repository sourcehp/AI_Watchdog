param([switch]$Tray)
$startInTray = $Tray.IsPresent
# AI Watchdog (v4)
# AI 프로그램이 일하는 동안 PC가 잠들지 않게 지키고, 일이 모두 끝나면 화면 끄기/절전/종료를 실행합니다.
#
# 실행: AIWatchdog.bat 더블클릭
# 창을 닫아도 트레이에서 계속 실행됩니다. 완전히 끄려면 트레이 아이콘 우클릭 -> 종료.
# 이 파일은 "UTF-8 (BOM 포함)"으로 저장해야 한글이 깨지지 않습니다.
# 주의: PowerShell 변수 이름은 대소문자를 구분하지 않습니다. 새 변수를 만들 때 기존 이름과 겹치지 않게 하세요.

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, System.Drawing, System.Security

$logPath = Join-Path $env:APPDATA 'AIWatchdog-error.log'
$settingsPath = Join-Path $env:APPDATA 'AIWatchdog.json'

# ---------------------------------------------------------------- 언어
# 번역은 lang 폴더의 <코드>.json 파일에 있습니다. 새 언어는 파일만 추가하면 목록에 나타납니다.
# 아래 영어 문구는 lang 폴더가 없거나 번역이 빠졌을 때 쓰는 기본값입니다.
$langDir = Join-Path $PSScriptRoot 'lang'
$enStrings = @{
    'x.tip.power' = 'Power and keep awake'
    'x.tip.settings' = 'Settings'
    'x.tip.min' = 'Minimize to taskbar'
    'x.tip.close' = 'Close window (keeps watching from the tray)'
    'x.now' = 'Right now'
    'act.word.1' = 'Screen off'
    'act.word.2' = 'Sleep'
    'act.word.4' = 'Hibernate'
    'act.word.3' = 'Shut down'
    'x.wake' = 'Keep awake for'
    'x.30m' = '30 min'
    'x.1h' = '1 hour'
    'x.2h' = '2 hours'
    'x.wakeoff' = 'Stop keeping awake'
    'x.cancel' = 'Cancel'
    'x.memory' = 'Memory'
    'x.network' = 'Network'
    'x.watched' = 'Watched apps'
    'x.manage' = 'Manage'
    'x.whenDone' = 'When AI finishes'
    'x.workEnd' = 'Done'
    'x.waitTip' = 'How long to wait after the AI goes quiet'
    'x.decrease' = 'Decrease'
    'x.increase' = 'Increase'
    'x.rules' = 'Rules'
    'x.tapToggle' = 'Tap to turn on or off'
    'x.chAwakeTip' = 'Keeps the PC awake while AI works'
    'x.chAwake' = 'While working'
    'x.chNetTip' = 'Keeps the PC awake during heavy network use'
    'x.download' = 'Downloads'
    'x.chAwayTip' = 'Sleeps when the AI is idle and nobody uses the PC'
    'x.away' = 'Away'
    'x.chDeadlineTip' = 'Sleeps or shuts down at a set time'
    'x.daily' = 'Daily off'
    'x.chLockTip' = 'Locks the PC if you step away while it is kept awake'
    'x.lock' = 'Lock screen'
    'x.chPushTip' = 'Sends finish and sleep alerts to your phone'
    'x.phone' = 'Phone'
    'x.targetsIntro' = 'If any app you turned on is working, the PC stays awake. When all are done, your chosen action runs.'
    'x.addRunning' = 'Add from running apps'
    'x.findByName' = 'Search by name'
    'x.pickHint' = 'Pick one, then press Add. Double-clicking works too.'
    'x.add' = 'Add'
    'x.sAwake' = 'Keep awake while working'
    'x.sAwakeHint' = 'The PC will not sleep while AI works'
    'x.display' = 'Keep the screen on too'
    'x.displayHint' = 'If off, only the screen turns off and the PC keeps working'
    'x.sNetHint' = 'Stays awake during heavy network use'
    'x.netSpeed' = 'Speed that counts as downloading'
    'x.sAfter' = 'After the AI finishes'
    'x.sAfterHint' = 'Choose the action and wait time on the main screen'
    'x.user' = 'Wait while I am using the PC'
    'x.userHint' = 'Will not run while the keyboard or mouse is in use'
    'x.idleTime' = 'Time without input'
    'x.awayHint' = 'Counts only while the AI is idle and there is no input. Waits if the PC is busy (CPU 25% or more).'
    'x.dailyHint' = 'Keeps the PC from staying on until morning'
    'x.time' = 'Time'
    'x.dlWait' = 'If AI is working, wait until it finishes'
    'x.dlWaitHint' = 'Skipped for the day if not done within 4 hours'
    'x.quiet' = 'Quiet hours'
    'x.quietHint' = 'No automatic shutdown during these hours'
    'x.from' = 'From'
    'x.to' = 'To'
    'x.awayFor' = 'Away for'
    'x.lockScreen' = 'Turn off the screen when locking'
    'x.push' = 'Phone alerts'
    'x.pushHint' = 'Get finish and sleep alerts on your phone'
    'x.topic' = 'Topic name'
    'x.topicHint' = 'Subscribe to this topic in the ntfy app. Anyone who knows the name can read it, so make it hard to guess.'
    'x.server' = 'Server'
    'x.sendTest' = 'Send test'
    'x.detect' = 'Detection'
    'x.detectHint' = 'How AI Watchdog decides an AI is working'
    'x.gpu' = 'Check GPU usage too'
    'x.gpuHint' = 'Also catches AI running on the graphics card'
    'x.cpuTh' = 'CPU use that counts as working'
    'x.grace' = 'Pause still counted as working'
    'x.cpuHint' = 'If a working AI shows as Idle in the list, lower the CPU value.'
    'x.display2' = 'Display and startup'
    'x.notify' = 'Notify when work finishes'
    'x.notifyHint' = 'Shows how long it worked and what happens next'
    'x.meters' = 'Show PC usage'
    'x.metersHint' = 'Shows CPU, memory, GPU, and network on the main screen'
    'x.startup' = 'Start with Windows'
    'x.startupHint' = 'Starts quietly in the tray'
    'x.appearance' = 'Theme'
    'x.appearanceHint' = 'Light, dark, or follow Windows'
    'theme.light' = 'Light'
    'theme.dark' = 'Dark'
    'theme.system' = 'System'
    'lang.label' = 'Language'
    'lang.hint' = 'Add a file to the lang folder to add a language'
    'c.alreadyAsk' = 'AI Watchdog is already running. You can open it from the tray icon at the right end of the taskbar.

If you see neither a window nor an icon, press Yes to close the old one and start again.'
    'x.tgToken' = 'Bot token'
    'x.tgChat' = 'Chat ID'
    'x.tgFind' = 'Find'
    'x.tgSteps' = '1. In Telegram, send /newbot to @BotFather to create a bot, then paste the token below.
2. Open a chat with your new bot and send it any message.
3. Press Find and the chat ID is filled in.'
    'x.tgSecure' = 'The token is stored encrypted with your Windows account on this PC.'
    'tg.needToken' = 'Paste the bot token first.'
    'tg.found' = 'Found: {0}'
    'tg.noMessage' = 'No messages to the bot yet. Send it any message in Telegram, then press Find again.'
    'tg.findFailed' = 'Could not look it up. Check the bot token and your internet connection.'
    'push.failedTg' = 'Could not send. Check the bot token, chat ID, and your internet connection.'
    'tg.err.token' = 'The bot token is not valid. Paste the whole token from @BotFather again (digits:letters).'
    'tg.err.chat' = 'Chat not found. Send /start to your bot, then press Find again.'
    'tg.err.blocked' = 'The bot cannot message you. Send /start to the bot in Telegram, and unblock it if you blocked it.'
    'tg.err.network' = 'Could not reach the Telegram server. Telegram may be blocked on work or school networks.'
    'tg.detail' = 'Details: {0}'
    'c.already' = 'AI Watchdog is already running. Open it from the tray icon at the right end of the taskbar.'
    'tray.open' = 'Open'
    'tray.wake1h' = 'Keep awake for 1 hour'
    'tray.exit' = 'Quit'
    'tray.hidden' = 'Still watching from the tray. Right-click the icon to quit.'
    'unit.sec' = '{0}s'
    'unit.min' = '{0} min'
    'unit.minsec' = '{0} min {1}s'
    'unit.hourmin' = '{0} h {1} min'
    'act.phrase.1' = 'the screen turns off'
    'act.phrase.2' = 'the PC goes to sleep'
    'act.phrase.3' = 'the PC shuts down'
    'act.phrase.4' = 'the PC hibernates'
    'hero.leave' = 'If left as is, {0}.'
    'notice.auto' = 'In {0} min, {1}.'
    'notice.away' = 'If the PC is not used for {0} min, {1}.'
    'away.hint' = 'When the AI is idle and the PC is unused for {0} min, {1}'
    'foot.deadlineWait' = 'Past the set time. As soon as the AI finishes, {0}.'
    'foot.deadline' = 'Every day at {0}: {1}'
    'foot.last' = 'Last AI activity: {0} ago'
    'foot.never' = 'No AI activity seen yet.'
    'foot.today' = 'AI work today: {0}'
    'foot.saved' = 'Changes are saved right away.'
    'hero.pendingSmall' = 'sec until {0}'
    'hero.pending.2' = 'Going to sleep soon'
    'hero.pending.3' = 'Shutting down soon'
    'hero.pending.4' = 'Hibernating soon'
    'hero.pendingDesc' = 'To keep using the PC, press Cancel or Esc.'
    'hero.left' = 'left'
    'hero.force' = 'Keeping awake'
    'hero.forceDesc' = 'Will not sleep until {0}.'
    'hero.working' = 'AI is working'
    'hero.workingDesc' = 'Keeping the PC awake while {0} works.'
    'hero.noHold' = 'Keep-awake is off, so Windows may sleep as usual.'
    'hero.worked' = 'time worked'
    'hero.until' = 'until {0}'
    'hero.done' = 'AI work is done'
    'hero.waitNet' = 'Waiting for the download to finish.'
    'hero.waitUser' = 'You are using the PC, so it is waiting. The countdown restarts when you stop.'
    'hero.idleUser' = 'Nobody is using the PC'
    'hero.download' = 'Downloading'
    'hero.downloadDesc' = 'Keeping the PC awake during heavy network use.'
    'hero.none' = 'None'
    'hero.noTargets' = 'No apps to watch'
    'hero.noTargetsDesc' = 'Turn on apps to watch under Manage.'
    'hero.off' = 'Off'
    'hero.offTitle' = 'Watched apps are not running'
    'hero.offDesc' = 'Start one and it will be watched automatically.'
    'hero.idle' = 'Idle'
    'hero.resting' = 'AI is resting'
    'rest.quiet' = 'Quiet hours: no automatic shutdown ({0}–{1}).'
    'rest.busy' = 'The PC is busy (CPU {0:0}%), so sleep is on hold.'
    'rest.auto.1' = 'When the AI finishes, the screen will turn off.'
    'rest.auto.2' = 'When the AI finishes, sleep will be scheduled.'
    'rest.auto.3' = 'When the AI finishes, shutdown will be scheduled.'
    'rest.auto.4' = 'When the AI finishes, hibernation will be scheduled.'
    'rest.windows' = 'The PC follows your Windows sleep settings.'
    'agent.empty' = 'No apps to watch. Turn some on under Manage.'
    'agent.checking' = 'Checking'
    'agent.cmd' = 'Running commands'
    'agent.running' = 'Running'
    'agent.working' = 'Working {0:0.#}%'
    'agent.mem' = 'Using {0:0.0} GB of memory'
    'agent.ai' = 'AI working'
    'agent.aiN' = 'AI working ({0})'
    'mode.alive' = 'While open'
    'mode.cpu' = 'By usage'
    'mode.tip' = 'By usage: counts as working only while it uses CPU or GPU.
While open: counts as working the whole time it runs.
Click to switch.'
    'target.remove' = 'Remove from list'
    'target.watchName' = 'Watch {0}'
    'pick.first' = 'Pick an app from the list first.'
    'pick.added' = 'Added: {0}'
    'title.targets' = 'Watched apps'
    'tip.back' = 'Back'
    'chip.on.awake' = 'Stay awake'
    'chip.after' = 'after {0} min'
    'chip.push' = 'Alerts on'
    'err.startup' = 'Could not change the startup setting: {0}'
    'tip.cpu' = 'CPU, {0} threads'
    'tip.ram' = '{0:0.0} of {1:0} GB in use'
    'tip.netQuiet' = 'Network is quiet'
    'tip.noGpu' = 'Cannot read GPU usage on this PC'
    'gpu.noHint' = 'Cannot read GPU usage on this PC, so only CPU is used.'
    'err.hibOff' = 'Hibernation is off on this PC, so Sleep is used instead. Run powercfg /h on in an admin PowerShell to turn it on.'
    'err.hibFail' = 'Could not hibernate, so the PC slept instead. Run powercfg /h on in an admin PowerShell to enable hibernation.'
    'notice.done' = '{0} finished'
    'notice.worked' = 'Worked for {0}.'
    'push.reason.auto' = 'AI work is done'
    'push.reason.away' = 'The PC has not been used for a while'
    'push.reason.deadline' = 'It is the scheduled time'
    'push.pending' = '{0}. In {1} seconds, {2}.'
    'push.test' = 'Alerts work. You will be notified here when work finishes.'
    'push.sending' = 'Sending...'
    'push.sent' = 'Sent. Check your phone.'
    'push.failed' = 'Could not send. Check the topic name and your internet connection.'
    'err.generic' = 'Error: {0}'
    'err.fatal' = 'AI Watchdog could not start.'
    'err.fatalLog' = 'Details are in this file:'
    'err.noLang' = 'The lang folder was not found, so English is shown.'
    'preset.python' = 'Python scripts'
}
$script:langs = @{}
$script:strings = @{}
$script:lang = 'en'
$script:culture = [System.Globalization.CultureInfo]::GetCultureInfo('en-US')
$script:langMissing = $false

function Load-Languages {
    $script:langs = @{}
    if (Test-Path $langDir) {
        foreach ($langFile in @(Get-ChildItem -Path $langDir -Filter '*.json' -ErrorAction SilentlyContinue)) {
            try {
                $doc = Get-Content -Path $langFile.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
                $code = ([string]$doc.code).Trim().ToLower()
                if (-not $code -or $null -eq $doc.strings) { continue }
                $table = @{}
                foreach ($prop in $doc.strings.PSObject.Properties) { $table[$prop.Name] = [string]$prop.Value }
                $ord = 999
                try { if ($null -ne $doc.order) { $ord = [int]$doc.order } } catch {}
                $nm = [string]$doc.name
                if (-not $nm) { $nm = $code }
                $script:langs[$code] = @{ code = $code; name = $nm; font = [string]$doc.font; culture = [string]$doc.culture; order = $ord; strings = $table }
            } catch {}
        }
    }
    $script:langMissing = ($script:langs.Count -eq 0)
    if (-not $script:langs.ContainsKey('en')) {
        $script:langs['en'] = @{ code = 'en'; name = 'English'; font = 'Segoe UI Variable Text, Segoe UI'; culture = 'en-US'; order = 1; strings = $enStrings }
    }
}
function Set-LanguageStrings([string]$code) {
    if (-not $script:langs.ContainsKey($code)) { $code = 'en' }
    $script:lang = $code
    $merged = @{}
    foreach ($k in $enStrings.Keys) { $merged[$k] = $enStrings[$k] }
    foreach ($k in $script:langs['en'].strings.Keys) { $merged[$k] = $script:langs['en'].strings[$k] }
    foreach ($k in $script:langs[$code].strings.Keys) { $merged[$k] = $script:langs[$code].strings[$k] }
    $script:strings = $merged
    try { $script:culture = [System.Globalization.CultureInfo]::GetCultureInfo($script:langs[$code].culture) }
    catch { $script:culture = [System.Globalization.CultureInfo]::InvariantCulture }
}
function T([string]$key) {
    if ($script:strings.ContainsKey($key)) { return [string]$script:strings[$key] }
    return $key
}
function Get-LangTitle {
    # 어떤 언어로 바뀌어도 찾을 수 있게 항상 "(Language)"를 붙임
    if ($script:lang -eq 'en') { return 'Language' }
    return (T 'lang.label') + ' (Language)'
}
function Get-StartLanguage {
    try {
        if (Test-Path $settingsPath) {
            $early = Get-Content $settingsPath -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($early.lang -and $script:langs.ContainsKey([string]$early.lang)) { return [string]$early.lang }
        }
    } catch {}
    $sysLang = [System.Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName.ToLower()
    if ($script:langs.ContainsKey($sysLang)) { return $sysLang }
    return 'en'
}
Load-Languages
Set-LanguageStrings (Get-StartLanguage)

try {

# ---------------------------------------------------------------- 중복 실행 방지
$script:mutex = New-Object System.Threading.Mutex($false, 'Local\AIWatchdogSingleton')
$script:showEvent = New-Object System.Threading.EventWaitHandle($false, [System.Threading.EventResetMode]::AutoReset, 'Local\AIWatchdogShow')
$owned = $false
try { $owned = $script:mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $owned = $true }
if (-not $owned) {
    # 이미 떠 있는 쪽에 창을 열라고 알림
    [void]$script:showEvent.Set()
    $answer = [System.Windows.MessageBox]::Show((T 'c.alreadyAsk'), 'AI Watchdog',
        [System.Windows.MessageBoxButton]::YesNo, [System.Windows.MessageBoxImage]::Information)
    if ($answer -ne [System.Windows.MessageBoxResult]::Yes) { return }
    # 화면 없이 남아 있는 예전 실행분 정리
    $oldRuns = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe' OR Name='pwsh.exe'" -ErrorAction SilentlyContinue |
        Where-Object { $_.ProcessId -ne $PID -and ([string]$_.CommandLine) -match 'AIWatchdog\.ps1|ClaudeTimer\.ps1|ClaudeAwakeManager\.ps1' })
    foreach ($old in $oldRuns) { try { Stop-Process -Id ([int]$old.ProcessId) -Force -ErrorAction Stop } catch {} }
    try { $owned = $script:mutex.WaitOne(5000) } catch [System.Threading.AbandonedMutexException] { $owned = $true }
    if (-not $owned) { return }
}

# ---------------------------------------------------------------- Windows API
Add-Type -Namespace AIWatchdog -Name Native -MemberDefinition @'
[DllImport("kernel32.dll")]
public static extern uint SetThreadExecutionState(uint esFlags);
[DllImport("powrprof.dll", SetLastError=true)]
public static extern bool SetSuspendState(bool hibernate, bool forceCritical, bool disableWakeEvent);
[DllImport("user32.dll")]
public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);

[StructLayout(LayoutKind.Sequential)]
public struct LASTINPUTINFO { public uint cbSize; public uint dwTime; }
[DllImport("user32.dll")]
public static extern bool GetLastInputInfo(ref LASTINPUTINFO plii);

[StructLayout(LayoutKind.Sequential)]
public class MEMORYSTATUSEX {
    public uint dwLength; public uint dwMemoryLoad;
    public ulong ullTotalPhys; public ulong ullAvailPhys;
    public ulong ullTotalPageFile; public ulong ullAvailPageFile;
    public ulong ullTotalVirtual; public ulong ullAvailVirtual; public ulong ullAvailExtendedVirtual;
    public MEMORYSTATUSEX() { dwLength = (uint)Marshal.SizeOf(typeof(MEMORYSTATUSEX)); }
}
[DllImport("kernel32.dll", SetLastError=true)]
[return: MarshalAs(UnmanagedType.Bool)]
public static extern bool GlobalMemoryStatusEx([In, Out] MEMORYSTATUSEX lpBuffer);

// [전체 바이트, 사용 중 바이트]
public static double[] Memory() {
    MEMORYSTATUSEX m = new MEMORYSTATUSEX();
    if (!GlobalMemoryStatusEx(m)) return new double[] { 0, 0 };
    return new double[] { (double)m.ullTotalPhys, (double)(m.ullTotalPhys - m.ullAvailPhys) };
}

[DllImport("user32.dll")]
public static extern bool LockWorkStation();

// 지금 누군가 화면을 켜 두라고 했는지 (영상 재생, 화상회의 등). 우리가 건 요청도 섞여 나오므로 부르는 쪽에서 걸러야 함
[DllImport("powrprof.dll")]
static extern uint CallNtPowerInformation(int level, IntPtr inBuf, uint inLen, out uint state, uint outLen);
public static bool DisplayRequired() {
    uint st;
    return CallNtPowerInformation(16, IntPtr.Zero, 0, out st, 4) == 0 && (st & 2) != 0;   // SystemExecutionState, ES_DISPLAY_REQUIRED
}

public static uint IdleMillis() {
    LASTINPUTINFO i = new LASTINPUTINFO();
    i.cbSize = (uint)Marshal.SizeOf(typeof(LASTINPUTINFO));
    if (!GetLastInputInfo(ref i)) return 0;
    return unchecked((uint)Environment.TickCount - i.dwTime);
}
'@

# 프로세스 목록·AI 대화 기록·창 열기 신호 (매초 PowerShell 로 전부 훑지 않게 C# 으로)
Add-Type -AssemblyName System.Web.Extensions
Add-Type -ReferencedAssemblies @(
    [System.Web.Script.Serialization.JavaScriptSerializer].Assembly.Location,
    [System.Windows.Threading.Dispatcher].Assembly.Location,
    [System.Collections.Generic.HashSet[int]].Assembly.Location) -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Web.Script.Serialization;

namespace AIWatchdog {

// 감시 대상 프로그램 하나의 측정값
public class TargetInfo {
    public bool Running;
    public double Mem;
    public int[] OwnIds = new int[0], DescIds = new int[0], ShellIds = new int[0];
    public double[] OwnCpus = new double[0], DescCpus = new double[0], ShellCpus = new double[0];   // 프로세스마다 누적 초
}

// 프로세스마다 최근 10번의 CPU % 평균을 내고 가장 큰 값을 돌려줌 (맥판 logic.js 의 busiestOf 와 같음).
// 전부 더하면 쉬는 프로세스 수십 개의 1~2%가 쌓여 늘 기준을 넘음.
public class CpuBook {
    const int Window = 10;
    Dictionary<int, double> prev = new Dictionary<int, double>();
    Dictionary<int, List<double>> hist = new Dictionary<int, List<double>>();
    public double Step(int[] ids, double[] cpus, double dt, bool first) {
        Dictionary<int, double> p2 = new Dictionary<int, double>();
        Dictionary<int, List<double>> h2 = new Dictionary<int, List<double>>();
        double best = 0;
        for (int i = 0; i < ids.Length; i++) {
            List<double> h; double before;
            if (first || !hist.TryGetValue(ids[i], out h)) h = new List<double>();
            if (!first && prev.TryGetValue(ids[i], out before)) h.Add(Math.Max(0.0, cpus[i] - before) * 100 / dt);
            if (h.Count > Window) h.RemoveAt(0);
            p2[ids[i]] = cpus[i]; h2[ids[i]] = h;
            double sum = 0; foreach (double v in h) sum += v;
            best = Math.Max(best, sum / Window);
        }
        prev = p2; hist = h2;
        return best;
    }
}

// 프로세스 목록: Toolhelp 스냅숏 한 번(이름·부모만, 가벼움)으로 훑고,
// CPU·메모리는 감시 대상과 그 하위 프로세스에만 읽음. (예전: Get-Process 전체 + WMI Win32_Process)
public static class Procs {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct PROCESSENTRY32W {
        public uint dwSize, cntUsage, th32ProcessID; public IntPtr th32DefaultHeapID;
        public uint th32ModuleID, cntThreads, th32ParentProcessID; public int pcPriClassBase; public uint dwFlags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string szExeFile;
    }
    [StructLayout(LayoutKind.Sequential)]
    struct PMC {
        public uint cb, PageFaultCount;
        public UIntPtr PeakWorkingSetSize, WorkingSetSize, QuotaPeakPagedPoolUsage, QuotaPagedPoolUsage,
            QuotaPeakNonPagedPoolUsage, QuotaNonPagedPoolUsage, PagefileUsage, PeakPagefileUsage;
    }
    [DllImport("kernel32.dll", SetLastError = true)] static extern IntPtr CreateToolhelp32Snapshot(uint flags, uint pid);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern bool Process32FirstW(IntPtr h, ref PROCESSENTRY32W e);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern bool Process32NextW(IntPtr h, ref PROCESSENTRY32W e);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    [DllImport("kernel32.dll")] static extern IntPtr OpenProcess(uint access, bool inherit, uint pid);
    [DllImport("kernel32.dll")] static extern bool GetProcessTimes(IntPtr h, out long c, out long e, out long k, out long u);
    [DllImport("kernel32.dll", EntryPoint = "K32GetProcessMemoryInfo")] static extern bool GetProcessMemoryInfo(IntPtr h, out PMC c, uint cb);

    static Dictionary<int, int> parent = new Dictionary<int, int>();
    static Dictionary<int, string> name = new Dictionary<int, string>();
    static Dictionary<int, List<int>> kids = new Dictionary<int, List<int>>();
    static Dictionary<int, double[]> usage = new Dictionary<int, double[]>();

    public static int Count { get { return name.Count; } }

    public static void Take() {
        parent.Clear(); name.Clear(); kids.Clear(); usage.Clear();
        IntPtr snap = CreateToolhelp32Snapshot(2, 0);   // TH32CS_SNAPPROCESS
        if (snap == IntPtr.Zero || snap == new IntPtr(-1)) return;
        try {
            PROCESSENTRY32W e = new PROCESSENTRY32W();
            e.dwSize = (uint)Marshal.SizeOf(typeof(PROCESSENTRY32W));
            if (!Process32FirstW(snap, ref e)) return;
            do {
                int pid = (int)e.th32ProcessID, pp = (int)e.th32ParentProcessID;
                if (pid == 0) continue;
                string n = (e.szExeFile ?? "").ToLowerInvariant();
                if (n.EndsWith(".exe")) n = n.Substring(0, n.Length - 4);
                name[pid] = n; parent[pid] = pp;
                List<int> l; if (!kids.TryGetValue(pp, out l)) { l = new List<int>(); kids[pp] = l; } l.Add(pid);
            } while (Process32NextW(snap, ref e));
        } finally { CloseHandle(snap); }
    }

    public static bool Any(string[] names) {
        foreach (string n in name.Values) if (Array.IndexOf(names, n) >= 0) return true;
        return false;
    }

    // [CPU 누적 초, 작업 집합 바이트]. 열 수 없는 프로세스(관리자 권한 등)는 0
    static double[] Usage(int pid) {
        double[] u;
        if (usage.TryGetValue(pid, out u)) return u;
        u = new double[] { 0, 0 };
        IntPtr h = OpenProcess(0x1000 | 0x0010, false, (uint)pid);          // QUERY_LIMITED_INFORMATION | VM_READ
        if (h == IntPtr.Zero) h = OpenProcess(0x1000, false, (uint)pid);
        if (h != IntPtr.Zero) {
            try {
                long c, x, k, us;
                if (GetProcessTimes(h, out c, out x, out k, out us)) u[0] = (k + us) / 1e7;
                PMC m;
                if (GetProcessMemoryInfo(h, out m, (uint)Marshal.SizeOf(typeof(PMC)))) u[1] = (double)m.WorkingSetSize.ToUInt64();
            } finally { CloseHandle(h); }
        }
        usage[pid] = u;
        return u;
    }

    // own = 이 대상의 이름들, helpers = 하위로 세지 않을 보조 프로세스, shells = 셸 (그 아래 명령은 "AI 가 실행한 명령")
    public static TargetInfo Target(string[] own, string[] helpers, string[] shells) {
        TargetInfo t = new TargetInfo();
        List<int> queue = new List<int>();
        HashSet<int> seen = new HashSet<int>(), underShell = new HashSet<int>();
        foreach (KeyValuePair<int, string> kv in name) if (Array.IndexOf(own, kv.Value) >= 0) { queue.Add(kv.Key); seen.Add(kv.Key); }
        t.Running = queue.Count > 0;
        t.OwnIds = queue.ToArray();
        List<double> ownCpu = new List<double>(), descCpu = new List<double>(), shellCpu = new List<double>();
        foreach (int pid in queue) { double[] u = Usage(pid); ownCpu.Add(u[0]); t.Mem += u[1]; }
        List<int> desc = new List<int>(), shell = new List<int>();
        for (int i = 0; i < queue.Count; i++) {
            int p = queue[i];
            List<int> ch;
            if (!kids.TryGetValue(p, out ch)) continue;
            bool parentShell = underShell.Contains(p) || Array.IndexOf(shells, name[p]) >= 0;
            foreach (int c in ch) {
                if (!seen.Add(c)) continue;
                queue.Add(c);
                if (parentShell) underShell.Add(c);
                string n = name[c];
                if (Array.IndexOf(own, n) >= 0 || Array.IndexOf(helpers, n) >= 0) continue;
                desc.Add(c);
                double[] u = Usage(c);
                descCpu.Add(u[0]); t.Mem += u[1];
                if (underShell.Contains(c)) { shell.Add(c); shellCpu.Add(u[0]); }
            }
        }
        t.DescIds = desc.ToArray(); t.ShellIds = shell.ToArray();
        t.OwnCpus = ownCpu.ToArray(); t.DescCpus = descCpu.ToArray(); t.ShellCpus = shellCpu.ToArray();
        return t;
    }
}

// AI 대화 기록 감시 (맥판 AILogs.swift 와 같은 동작):
// Claude Code(%USERPROFILE%\.claude\projects)·Codex(%USERPROFILE%\.codex\sessions)의 *.jsonl 이 바뀌면
// 파일 끝에서 "시각(timestamp)이 찍힌 마지막 줄"을 요약해 둠. 파일이 바뀔 때만 읽음 (FileSystemWatcher).
public class LogEntry { public double T; public string Type = "", Sub = "", Stop = ""; public bool Tool; }

public static class AiLogs {
    static readonly object gate = new object();
    static Dictionary<string, string[]> roots = new Dictionary<string, string[]>();
    static Dictionary<string, Dictionary<string, LogEntry>> entries = new Dictionary<string, Dictionary<string, LogEntry>>();
    static HashSet<string> dirty = new HashSet<string>();
    static Dictionary<string, long> sizes = new Dictionary<string, long>();   // 본 적 있는 파일의 마지막 크기
    static List<FileSystemWatcher> watchers = new List<FileSystemWatcher>();
    const double Keep = 40 * 60;

    public static void Start() {
        string home = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
        List<string> claude = new List<string> { Path.Combine(home, ".claude", "projects") };
        string env = Environment.GetEnvironmentVariable("CLAUDE_CONFIG_DIR");
        if (!string.IsNullOrEmpty(env)) claude.Add(Path.Combine(env, "projects"));
        Add("claude", claude.ToArray());
        Add("codex", new string[] { Path.Combine(home, ".codex", "sessions") });
    }

    static void Add(string key, string[] dirs) {
        List<string> found = new List<string>();
        foreach (string d in dirs) if (Directory.Exists(d)) found.Add(d);
        if (found.Count == 0) return;
        roots[key] = found.ToArray();
        entries[key] = new Dictionary<string, LogEntry>();
        DateTime cutoff = DateTime.UtcNow.AddDays(-1);
        foreach (string d in found) {
            try {
                foreach (string f in Directory.EnumerateFiles(d, "*.jsonl", SearchOption.AllDirectories))
                    if (File.GetLastWriteTimeUtc(f) > cutoff) lock (gate) dirty.Add(f);
            } catch { }
            FileSystemWatcher w = new FileSystemWatcher(d, "*.jsonl");
            w.IncludeSubdirectories = true;
            w.NotifyFilter = NotifyFilters.LastWrite | NotifyFilters.FileName | NotifyFilters.Size;
            w.Changed += (s, e) => { lock (gate) dirty.Add(e.FullPath); };
            w.Created += (s, e) => { lock (gate) dirty.Add(e.FullPath); };
            w.InternalBufferSize = 64 * 1024;
            w.EnableRaisingEvents = true;
            watchers.Add(w);
        }
    }

    public static bool Has(string key) { return entries.ContainsKey(key); }

    // 바뀐 파일만 읽고, 최근 40분 안의 줄 요약을 돌려줌
    public static LogEntry[] Snapshot(string key) {
        string[] todo;
        lock (gate) { todo = new string[dirty.Count]; dirty.CopyTo(todo); dirty.Clear(); }
        // 프로그램이 파일을 연 채로 덧붙이면(Codex) 윈도우가 바뀌었다고 알려 주지 않을 수 있음 → 본 적 있는 파일은 크기도 확인
        HashSet<string> read = new HashSet<string>(todo);
        foreach (string f in new List<string>(sizes.Keys)) { long n = Size(f); if (n < 0) sizes.Remove(f); else if (n != sizes[f]) read.Add(f); }
        foreach (string f in read) {
            sizes[f] = Size(f);
            foreach (KeyValuePair<string, string[]> r in roots) {
                foreach (string d in r.Value) {
                    if (f.StartsWith(d, StringComparison.OrdinalIgnoreCase)) {
                        LogEntry e = Read(f);
                        if (e != null) entries[r.Key][f] = e; else entries[r.Key].Remove(f);
                    }
                }
            }
        }
        Dictionary<string, LogEntry> m;
        if (!entries.TryGetValue(key, out m)) return null;
        double now = (DateTime.UtcNow - new DateTime(1970, 1, 1)).TotalSeconds;
        List<LogEntry> outList = new List<LogEntry>();
        foreach (LogEntry e in m.Values) if (now - e.T < Keep) outList.Add(e);
        return outList.ToArray();
    }

    static long Size(string path) {
        // 폴더 목록의 크기는 늦게 바뀌므로 직접 열어서 봄
        try { using (FileStream fs = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete)) return fs.Length; } catch { return -1; }
    }

    static LogEntry Read(string path) {
        try {
            using (FileStream fs = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete)) {
                long size = fs.Length, chunk = 512 * 1024, start = size > chunk ? size - chunk : 0;
                fs.Seek(start, SeekOrigin.Begin);
                byte[] buf = new byte[size - start];
                int got = 0; while (got < buf.Length) { int n = fs.Read(buf, got, buf.Length - got); if (n <= 0) break; got += n; }
                string[] lines = Encoding.UTF8.GetString(buf, 0, got).Split('\n');
                JavaScriptSerializer js = new JavaScriptSerializer(); js.MaxJsonLength = int.MaxValue;
                for (int i = lines.Length - 1; i >= (start > 0 ? 1 : 0); i--) {
                    string line = lines[i].Trim();
                    if (line.Length == 0 || line.IndexOf("\"timestamp\"", StringComparison.Ordinal) < 0) continue;
                    Dictionary<string, object> o;
                    try { o = js.DeserializeObject(line) as Dictionary<string, object>; } catch { continue; }
                    if (o == null || !o.ContainsKey("timestamp")) continue;
                    DateTime ts;
                    if (!DateTime.TryParse(Convert.ToString(o["timestamp"]), null, System.Globalization.DateTimeStyles.AdjustToUniversal | System.Globalization.DateTimeStyles.AssumeUniversal, out ts)) continue;
                    // Codex 의 토큰 집계 줄은 명령 실행 중에도, 턴이 끝난 뒤에도 끼어들어서 상태를 가림 → 그 앞줄을 봄
                    object pl; if (o.TryGetValue("payload", out pl) && Str(pl as Dictionary<string, object>, "type") == "token_count") continue;
                    return Summary(o, (ts - new DateTime(1970, 1, 1)).TotalSeconds);
                }
            }
        } catch { }
        return null;
    }

    static string Str(Dictionary<string, object> o, string k) { object v; return o != null && o.TryGetValue(k, out v) && v is string ? (string)v : null; }

    static LogEntry Summary(Dictionary<string, object> o, double t) {
        object mo, po; o.TryGetValue("message", out mo); o.TryGetValue("payload", out po);
        Dictionary<string, object> msg = mo as Dictionary<string, object>, payload = po as Dictionary<string, object>;
        string ptype = Str(payload, "type");
        bool tool = ptype == "function_call" || ptype == "local_shell_call" || ptype == "custom_tool_call";
        object co; if (msg != null && msg.TryGetValue("content", out co) && co is object[])
            foreach (object c in (object[])co) { Dictionary<string, object> cd = c as Dictionary<string, object>; if (Str(cd, "type") == "tool_use") tool = true; }
        LogEntry e = new LogEntry();
        e.T = t; e.Type = Str(o, "type") ?? ""; e.Tool = tool;
        e.Sub = Str(o, "subtype") ?? ptype ?? Str(o, "operation") ?? "";
        e.Stop = Str(msg, "stop_reason") ?? "";
        return e;
    }
}

// 다른 곳에서 신호가 오면(두 번째 실행 → 창 열기) 화면 스레드에서 바로 실행. 매초 확인하지 않음.
public static class Signal {
    public static void OnSet(WaitHandle h, System.Windows.Threading.Dispatcher d, Action a) {
        ThreadPool.RegisterWaitForSingleObject(h, delegate (object s, bool timedOut) { d.BeginInvoke(a); }, null, -1, false);
    }
}
}
'@
[AIWatchdog.AiLogs]::Start()

$ES_HOLD         = [uint32]2147483649   # ES_CONTINUOUS | ES_SYSTEM_REQUIRED
$ES_HOLD_DISPLAY = [uint32]2147483651   # + ES_DISPLAY_REQUIRED
$ES_RELEASE      = [uint32]2147483648   # ES_CONTINUOUS

# ---------------------------------------------------------------- 기본 감시 대상
$presets = @(
    @{ id = 'claude';      label = 'Claude';          names = 'claude';             mode = 'cpu'; logs = 'claude' }
    @{ id = 'chatgpt';     label = 'ChatGPT';         names = 'ChatGPT';            mode = 'cpu' }
    @{ id = 'codex';       label = 'Codex';           names = 'codex';              mode = 'cpu'; logs = 'codex' }
    @{ id = 'cursor';      label = 'Cursor';          names = 'Cursor';             mode = 'cpu' }
    @{ id = 'antigravity'; label = 'Antigravity';     names = 'Antigravity';        mode = 'cpu' }
    @{ id = 'ollama';      label = 'Ollama';          names = 'ollama, ollama app'; mode = 'cpu' }
    @{ id = 'lmstudio';    label = 'LM Studio';       names = 'LM Studio';          mode = 'cpu' }
    @{ id = 'python';      label = 'Python 스크립트'; names = 'python, pythonw';    mode = 'alive' }
)
$iconData = @{
    sun = 'M8,12 A4,4 0 1 1 16,12 A4,4 0 1 1 8,12 Z M12,2.5 V4.5 M12,19.5 V21.5 M2.5,12 H4.5 M19.5,12 H21.5 M5.3,5.3 L6.7,6.7 M17.3,17.3 L18.7,18.7 M5.3,18.7 L6.7,17.3 M17.3,6.7 L18.7,5.3'
    moon = 'M19.5,14.8 A8,8 0 1 1 9.2,4.5 A6.3,6.3 0 0 0 19.5,14.8 Z'
    hib = 'M17.5,16 A7.2,7.2 0 1 1 8.3,6.8 A5.6,5.6 0 0 0 17.5,16 Z M14,3 H19 L14,8.5 H19'
    power = 'M12,3 V11 M7,6.4 A7.6,7.6 0 1 0 17,6.4'
    screen = 'M3.5,5 H20.5 V16 H3.5 Z M9,20 H15 M12,16 V20 M3,3.5 L21,18.5'
    down = 'M12,3.5 V14 M7.5,9.8 L12,14.3 L16.5,9.8 M4.5,16.5 V20 H19.5 V16.5'
    away = 'M9,7.5 A3,3 0 1 1 15,7.5 A3,3 0 1 1 9,7.5 Z M5.5,20 A6.5,6.5 0 0 1 18.5,20'
    clock = 'M3.5,12 A8.5,8.5 0 1 1 20.5,12 A8.5,8.5 0 1 1 3.5,12 Z M12,7 V12 L15.5,14'
    lock = 'M6,11 H18 V20.5 H6 Z M8.5,11 V8 A3.5,3.5 0 0 1 15.5,8 V11'
    phone = 'M8.5,3 H15.5 A1.5,1.5 0 0 1 17,4.5 V19.5 A1.5,1.5 0 0 1 15.5,21 H8.5 A1.5,1.5 0 0 1 7,19.5 V4.5 A1.5,1.5 0 0 1 8.5,3 Z M11,18 H13'
    spark = 'M12,3 C12.6,8.2 15.8,11.4 21,12 C15.8,12.6 12.6,15.8 12,21 C11.4,15.8 8.2,12.6 3,12 C8.2,11.4 11.4,8.2 12,3 Z'
    bell = 'M6,16.5 V11 A6,6 0 0 1 18,11 V16.5 L19.5,18 H4.5 Z M10,20.5 H14'
    eye = 'M2.5,12 C5,7 8.5,5 12,5 C15.5,5 19,7 21.5,12 C19,17 15.5,19 12,19 C8.5,19 5,17 2.5,12 Z M9.5,12 A2.5,2.5 0 1 1 14.5,12 A2.5,2.5 0 1 1 9.5,12 Z'
    gauge = 'M4,16 A8,8 0 1 1 20,16 M12,16 L15.5,10.5'
    gear = 'M9,12 A3,3 0 1 1 15,12 A3,3 0 1 1 9,12 Z M12,3 V5.5 M12,18.5 V21 M3,12 H5.5 M18.5,12 H21 M5.6,5.6 L7.4,7.4 M16.6,16.6 L18.4,18.4 M5.6,18.4 L7.4,16.6 M16.6,7.4 L18.4,5.6'
    quiet = 'M3.5,12 A8.5,8.5 0 1 1 20.5,12 A8.5,8.5 0 1 1 3.5,12 Z M10,9 V15 M14,9 V15'
    tune = 'M4,7 H14 M18,7 H20 M4,17 H6 M10,17 H20 M14,5 V9 M18,5 V9 M6,15 V19 M10,15 V19'
}
$helperNames = @('conhost', 'crashpad_handler', 'werfault', 'openconsole')
$shellNames = @('cmd', 'powershell', 'pwsh', 'bash', 'sh', 'wsl', 'git-bash')

# ---------------------------------------------------------------- 화면 (XAML)
$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="AI Watchdog" Width="392" SizeToContent="Height"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        ResizeMode="NoResize" WindowStartupLocation="CenterScreen"
        FontFamily="{DynamicResource AppFont}" FontSize="13"
        Foreground="{DynamicResource C_1F2633}" UseLayoutRounding="True">
  <Window.Resources>

    <Style x:Key="Chrome" TargetType="Button">
      <Setter Property="Width" Value="34"/>
      <Setter Property="Height" Value="30"/>
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="Foreground" Value="{DynamicResource C_677084}"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="B" CornerRadius="8" Background="{TemplateBinding Background}" BorderBrush="Transparent" BorderThickness="2">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" TextElement.FontFamily="Segoe MDL2 Assets"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="B" Property="Background" Value="{DynamicResource C_E8EBF2}"/>
                <Setter Property="Foreground" Value="{DynamicResource C_1F2633}"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="B" Property="BorderBrush" Value="{DynamicResource C_5566D4}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Ghost" TargetType="Button">
      <Setter Property="Foreground" Value="{DynamicResource C_1F2633}"/>
      <Setter Property="Padding" Value="12,9"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="B" CornerRadius="10" Background="{DynamicResource C_FFFFFF}" BorderBrush="{DynamicResource C_DDE2EA}" BorderThickness="1" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="B" Property="Background" Value="{DynamicResource C_F1F3F8}"/>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="B" Property="Background" Value="{DynamicResource C_E4E8EF}"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="B" Property="BorderBrush" Value="{DynamicResource C_5566D4}"/>
                <Setter TargetName="B" Property="BorderThickness" Value="2"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter Property="Opacity" Value="0.4"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Step" TargetType="Button">
      <Setter Property="Width" Value="30"/>
      <Setter Property="Height" Value="30"/>
      <Setter Property="FontSize" Value="10"/>
      <Setter Property="Foreground" Value="{DynamicResource C_1F2633}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="B" CornerRadius="9" Background="{DynamicResource C_FFFFFF}" BorderBrush="{DynamicResource C_DDE2EA}" BorderThickness="1">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" TextElement.FontFamily="Segoe MDL2 Assets"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="B" Property="Background" Value="{DynamicResource C_F1F3F8}"/>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="B" Property="Background" Value="{DynamicResource C_E4E8EF}"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="B" Property="BorderBrush" Value="{DynamicResource C_5566D4}"/>
                <Setter TargetName="B" Property="BorderThickness" Value="2"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Solid" TargetType="Button">
      <Setter Property="Background" Value="{DynamicResource C_DA5442}"/>
      <Setter Property="Foreground" Value="{DynamicResource C_FFFFFF}"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="FontSize" Value="14"/>
      <Setter Property="Padding" Value="34,10"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="B" CornerRadius="12" Background="{TemplateBinding Background}" BorderBrush="Transparent" BorderThickness="2" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="B" Property="Opacity" Value="0.88"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="B" Property="BorderBrush" Value="{DynamicResource C_1F2633}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Link" TargetType="Button">
      <Setter Property="Foreground" Value="{DynamicResource C_4453B8}"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="B" Background="Transparent" BorderBrush="Transparent" BorderThickness="0,0,0,1" Padding="0,1">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="B" Property="BorderBrush" Value="{DynamicResource C_4453B8}"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="B" Property="BorderBrush" Value="{DynamicResource C_4453B8}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Switch" TargetType="CheckBox">
      <Setter Property="Foreground" Value="{DynamicResource C_1F2633}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Grid Background="Transparent">
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>
              <ContentPresenter VerticalAlignment="Center" Margin="0,0,14,0"/>
              <Border x:Name="Ring" Grid.Column="1" Width="46" Height="30" CornerRadius="15" BorderBrush="{DynamicResource C_5566D4}" BorderThickness="2" Opacity="0"/>
              <Border x:Name="Track" Grid.Column="1" Width="38" Height="22" CornerRadius="11" Background="{DynamicResource C_D3D8E1}">
                <Border x:Name="Knob" Width="16" Height="16" CornerRadius="8" Background="{DynamicResource C_KNOB}" HorizontalAlignment="Left" Margin="3,0,0,0"/>
              </Border>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Track" Property="Background" Value="{DynamicResource C_SWON}"/>
                <Setter TargetName="Knob" Property="HorizontalAlignment" Value="Right"/>
                <Setter TargetName="Knob" Property="Margin" Value="0,0,3,0"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="Ring" Property="Opacity" Value="1"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter Property="Opacity" Value="0.4"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Segment" TargetType="RadioButton">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Foreground" Value="{DynamicResource C_677084}"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="B" CornerRadius="8" Background="Transparent" BorderBrush="Transparent" BorderThickness="2" Padding="0,6">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter Property="Foreground" Value="{DynamicResource C_1F2633}"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="B" Property="Background" Value="{DynamicResource C_FFFFFF}"/>
                <Setter Property="Foreground" Value="{DynamicResource C_1F2633}"/>
                <Setter Property="FontWeight" Value="SemiBold"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="B" Property="BorderBrush" Value="{DynamicResource C_5566D4}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Pill" TargetType="RadioButton">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Foreground" Value="{DynamicResource C_677084}"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="B" CornerRadius="15" Background="{DynamicResource C_FFFFFF}" BorderBrush="{DynamicResource C_DDE2EA}" BorderThickness="1" Padding="12,6">
              <ContentPresenter VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter Property="Foreground" Value="{DynamicResource C_1F2633}"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="B" Property="BorderBrush" Value="{DynamicResource C_5566D4}"/>
                <Setter TargetName="B" Property="BorderThickness" Value="2"/>
                <Setter TargetName="B" Property="Padding" Value="11,5"/>
                <Setter Property="Foreground" Value="{DynamicResource C_1F2633}"/>
                <Setter Property="FontWeight" Value="SemiBold"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="B" Property="BorderBrush" Value="{DynamicResource C_5566D4}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="8"/>
      <Setter Property="MinWidth" Value="8"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Track x:Name="PART_Track" IsDirectionReversed="True">
              <Track.Thumb>
                <Thumb>
                  <Thumb.Template>
                    <ControlTemplate TargetType="Thumb">
                      <Border CornerRadius="3" Background="{DynamicResource C_C9CED8}" Margin="1,2"/>
                    </ControlTemplate>
                  </Thumb.Template>
                </Thumb>
              </Track.Thumb>
            </Track>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Field" TargetType="TextBox">
      <Setter Property="CaretBrush" Value="{DynamicResource C_1F2633}"/>
      <Setter Property="Foreground" Value="{DynamicResource C_1F2633}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border x:Name="B" CornerRadius="8" Background="{DynamicResource C_FFFFFF}" BorderBrush="{DynamicResource C_DDE2EA}" BorderThickness="1" Padding="8,6">
              <ScrollViewer x:Name="PART_ContentHost"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="B" Property="BorderBrush" Value="{DynamicResource C_5566D4}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="PickItem" TargetType="ListBoxItem">
      <Setter Property="Foreground" Value="{DynamicResource C_1F2633}"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ListBoxItem">
            <Border x:Name="B" CornerRadius="6" Padding="8,5" Background="Transparent">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="B" Property="Background" Value="{DynamicResource C_F1F3F8}"/>
              </Trigger>
              <Trigger Property="IsSelected" Value="True">
                <Setter TargetName="B" Property="Background" Value="{DynamicResource C_E2E6F8}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Item" TargetType="Button">
      <Setter Property="Foreground" Value="{DynamicResource C_1F2633}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="B" CornerRadius="8" Background="Transparent" BorderBrush="Transparent" BorderThickness="2" Padding="10,7">
              <ContentPresenter HorizontalAlignment="Left" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="B" Property="Background" Value="{DynamicResource C_F1F3F8}"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="B" Property="BorderBrush" Value="{DynamicResource C_5566D4}"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter Property="Opacity" Value="0.4"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Round" TargetType="Button">
      <Setter Property="Width" Value="24"/>
      <Setter Property="Height" Value="24"/>
      <Setter Property="FontSize" Value="9"/>
      <Setter Property="Foreground" Value="{DynamicResource C_677084}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="B" CornerRadius="12" Background="{DynamicResource C_F1F3F8}" BorderBrush="Transparent" BorderThickness="2">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" TextElement.FontFamily="Segoe MDL2 Assets"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="B" Property="Background" Value="{DynamicResource C_E4E8EF}"/>
                <Setter Property="Foreground" Value="{DynamicResource C_1F2633}"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="B" Property="BorderBrush" Value="{DynamicResource C_5566D4}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Tile" TargetType="RadioButton">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Foreground" Value="{DynamicResource C_677084}"/>
      <Setter Property="BorderBrush" Value="{DynamicResource C_8A93A5}"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="B" CornerRadius="9" Background="Transparent" BorderBrush="Transparent" BorderThickness="2" Padding="0,7,0,6">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter Property="Foreground" Value="{DynamicResource C_1F2633}"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="B" Property="Background" Value="{DynamicResource C_FFFFFF}"/>
                <Setter Property="BorderBrush" Value="{DynamicResource C_5566D4}"/>
                <Setter Property="Foreground" Value="{DynamicResource C_1F2633}"/>
                <Setter Property="FontWeight" Value="SemiBold"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="B" Property="BorderBrush" Value="{DynamicResource C_5566D4}"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter Property="Opacity" Value="0.5"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Chip" TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Foreground" Value="{DynamicResource C_1F2633}"/>
      <Setter Property="Margin" Value="4"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Grid>
              <Border x:Name="B" CornerRadius="12" Background="{DynamicResource C_FFFFFF}" BorderBrush="{TemplateBinding Background}" BorderThickness="1.5" Padding="4,10,4,8">
                <ContentPresenter HorizontalAlignment="Center"/>
              </Border>
              <Border x:Name="F" CornerRadius="12" BorderBrush="{DynamicResource C_5566D4}" BorderThickness="2" Opacity="0"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="False">
                <Setter TargetName="B" Property="Background" Value="Transparent"/>
                <Setter TargetName="B" Property="BorderBrush" Value="{DynamicResource C_DDE2EA}"/>
                <Setter TargetName="B" Property="BorderThickness" Value="1"/>
                <Setter Property="BorderBrush" Value="{DynamicResource C_A3AAB8}"/>
                <Setter Property="Foreground" Value="{DynamicResource C_677084}"/>
              </Trigger>
              <MultiTrigger>
                <MultiTrigger.Conditions>
                  <Condition Property="IsChecked" Value="False"/>
                  <Condition Property="IsMouseOver" Value="True"/>
                </MultiTrigger.Conditions>
                <Setter TargetName="B" Property="Background" Value="{DynamicResource C_F1F3F8}"/>
              </MultiTrigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="F" Property="Opacity" Value="1"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="ChipLamp" TargetType="CheckBox" BasedOn="{StaticResource Chip}">
      <Setter Property="BorderBrush" Value="{DynamicResource C_E99A2C}"/>
      <Setter Property="Background" Value="{DynamicResource C_F3D19B}"/>
    </Style>
    <Style x:Key="ChipMoon" TargetType="CheckBox" BasedOn="{StaticResource Chip}">
      <Setter Property="BorderBrush" Value="{DynamicResource C_5566D4}"/>
      <Setter Property="Background" Value="{DynamicResource C_C3C9F1}"/>
    </Style>
    <Style x:Key="ChipInk" TargetType="CheckBox" BasedOn="{StaticResource Chip}">
      <Setter Property="BorderBrush" Value="{DynamicResource C_1F2633}"/>
      <Setter Property="Background" Value="{DynamicResource C_C9CED8}"/>
    </Style>

    <Style x:Key="Section" TargetType="TextBlock">
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Foreground" Value="{DynamicResource C_677084}"/>
      <Setter Property="Margin" Value="0,20,0,0"/>
    </Style>

    <Style x:Key="Hint" TargetType="TextBlock">
      <Setter Property="FontSize" Value="11.5"/>
      <Setter Property="Foreground" Value="{DynamicResource C_7A8396}"/>
      <Setter Property="TextWrapping" Value="Wrap"/>
      <Setter Property="Margin" Value="0,2,0,0"/>
    </Style>
  </Window.Resources>

  <Grid Margin="14">
    <Border CornerRadius="18" Background="{DynamicResource C_F7F8FB}">
      <Border.Effect>
        <DropShadowEffect BlurRadius="22" ShadowDepth="3" Direction="270" Opacity="0.22" Color="#1F2633"/>
      </Border.Effect>
    </Border>
    <Border CornerRadius="18" Background="{DynamicResource C_F7F8FB}" BorderBrush="{DynamicResource C_DDE2EA}" BorderThickness="1">
      <StackPanel>

        <Grid x:Name="TitleBar" Background="Transparent" Height="46" Margin="20,6,10,0">
          <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
          <TextBlock x:Name="TitleText" Text="AI Watchdog" VerticalAlignment="Center" FontWeight="SemiBold" TextTrimming="CharacterEllipsis" Margin="0,0,8,0"/>
          <StackPanel Grid.Column="1" Orientation="Horizontal" HorizontalAlignment="Right">
            <Button x:Name="BtnPower" Style="{StaticResource Chrome}" Content="&#xE7E8;" ToolTip="{DynamicResource s_x_tip_power}"/>
            <Button x:Name="BtnSettings" Style="{StaticResource Chrome}" Content="&#xE713;" ToolTip="{DynamicResource s_x_tip_settings}"/>
            <Button x:Name="BtnMin" Style="{StaticResource Chrome}" Content="&#xE921;" ToolTip="{DynamicResource s_x_tip_min}"/>
            <Button x:Name="BtnClose" Style="{StaticResource Chrome}" Content="&#xE8BB;" ToolTip="{DynamicResource s_x_tip_close}"/>
          </StackPanel>
          <Popup x:Name="PowerPop" PlacementTarget="{Binding ElementName=BtnPower}" Placement="Bottom"
                 HorizontalOffset="-196" StaysOpen="False" AllowsTransparency="True" PopupAnimation="Fade">
            <Border Background="{DynamicResource C_FFFFFF}" BorderBrush="{DynamicResource C_DDE2EA}" BorderThickness="1" CornerRadius="12" Padding="6" Margin="6,4,10,12" Width="214">
              <Border.Effect>
                <DropShadowEffect BlurRadius="16" ShadowDepth="2" Direction="270" Opacity="0.18" Color="#1F2633"/>
              </Border.Effect>
              <StackPanel>
                <TextBlock Text="{DynamicResource s_x_now}" FontSize="11.5" Foreground="{DynamicResource C_7A8396}" Margin="12,6,0,4"/>
                <Button x:Name="PmScreen" Style="{StaticResource Item}">
                  <StackPanel Orientation="Horizontal"><Viewbox Width="18" Height="18"><Canvas Width="24" Height="24"><Path Data="M3.5,5 H20.5 V16 H3.5 Z M9,20 H15 M12,16 V20 M3,3.5 L21,18.5" Stroke="{DynamicResource C_1F2633}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox><TextBlock Text="{DynamicResource s_act_word_1}" Margin="10,0,0,0" VerticalAlignment="Center"/></StackPanel>
                </Button>
                <Button x:Name="PmSleep" Style="{StaticResource Item}">
                  <StackPanel Orientation="Horizontal"><Viewbox Width="18" Height="18"><Canvas Width="24" Height="24"><Path Data="M19.5,14.8 A8,8 0 1 1 9.2,4.5 A6.3,6.3 0 0 0 19.5,14.8 Z" Stroke="{DynamicResource C_1F2633}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox><TextBlock Text="{DynamicResource s_act_word_2}" Margin="10,0,0,0" VerticalAlignment="Center"/></StackPanel>
                </Button>
                <Button x:Name="PmHib" Style="{StaticResource Item}">
                  <StackPanel Orientation="Horizontal"><Viewbox Width="18" Height="18"><Canvas Width="24" Height="24"><Path Data="M17.5,16 A7.2,7.2 0 1 1 8.3,6.8 A5.6,5.6 0 0 0 17.5,16 Z M14,3 H19 L14,8.5 H19" Stroke="{DynamicResource C_1F2633}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox><TextBlock Text="{DynamicResource s_act_word_4}" Margin="10,0,0,0" VerticalAlignment="Center"/></StackPanel>
                </Button>
                <Button x:Name="PmShut" Style="{StaticResource Item}">
                  <StackPanel Orientation="Horizontal"><Viewbox Width="18" Height="18"><Canvas Width="24" Height="24"><Path Data="M12,3 V11 M7,6.4 A7.6,7.6 0 1 0 17,6.4" Stroke="{DynamicResource C_1F2633}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox><TextBlock Text="{DynamicResource s_act_word_3}" Margin="10,0,0,0" VerticalAlignment="Center"/></StackPanel>
                </Button>
                <Border Height="1" Background="{DynamicResource C_EEF0F4}" Margin="8,6,8,6"/>
                <StackPanel Orientation="Horizontal" Margin="12,2,0,4"><Viewbox Width="14" Height="14"><Canvas Width="24" Height="24"><Path Data="M8,12 A4,4 0 1 1 16,12 A4,4 0 1 1 8,12 Z M12,2.5 V4.5 M12,19.5 V21.5 M2.5,12 H4.5 M19.5,12 H21.5 M5.3,5.3 L6.7,6.7 M17.3,17.3 L18.7,18.7 M5.3,18.7 L6.7,17.3 M17.3,6.7 L18.7,5.3" Stroke="{DynamicResource C_E99A2C}" StrokeThickness="2" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox><TextBlock Text="{DynamicResource s_x_wake}" FontSize="11.5" Foreground="{DynamicResource C_7A8396}" Margin="6,0,0,0" VerticalAlignment="Center"/></StackPanel>
                <Button x:Name="PmWake30" Style="{StaticResource Item}" Content="{DynamicResource s_x_30m}"/>
                <Button x:Name="PmWake60" Style="{StaticResource Item}" Content="{DynamicResource s_x_1h}"/>
                <Button x:Name="PmWake120" Style="{StaticResource Item}" Content="{DynamicResource s_x_2h}"/>
                <Button x:Name="PmWakeOff" Style="{StaticResource Item}" Content="{DynamicResource s_x_wakeoff}"/>
              </StackPanel>
            </Border>
          </Popup>
        </Grid>

        <!-- 메인 화면 -->
        <StackPanel x:Name="MainView">
          <Grid Width="200" Height="200" Margin="0,2,0,0">
            <Ellipse x:Name="Glow" Width="200" Height="200" Opacity="0" IsHitTestVisible="False">
              <Ellipse.Fill>
                <RadialGradientBrush>
                  <GradientStop Color="#00F6C47A" Offset="0.6"/>
                  <GradientStop Color="#A6F6C47A" Offset="0.82"/>
                  <GradientStop Color="#00F6C47A" Offset="1"/>
                </RadialGradientBrush>
              </Ellipse.Fill>
            </Ellipse>
            <Ellipse Width="176" Height="176" Stroke="{DynamicResource C_E3E7EE}" StrokeThickness="12"/>
            <Path x:Name="RingArc" StrokeThickness="12" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
                  HorizontalAlignment="Left" VerticalAlignment="Top"/>
            <StackPanel VerticalAlignment="Center" HorizontalAlignment="Center">
              <TextBlock x:Name="BigText" Text="" FontFamily="{DynamicResource DisplayFont}"
                         FontSize="44" FontWeight="Light" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center"/>
              <TextBlock x:Name="SmallText" Text="" FontSize="12" Foreground="{DynamicResource C_677084}" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center"/>
            </StackPanel>
          </Grid>

          <TextBlock x:Name="StateTitle" FontSize="18" FontWeight="SemiBold" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center" Margin="0,10,0,0"/>
          <TextBlock x:Name="StateDesc" Foreground="{DynamicResource C_677084}" TextWrapping="Wrap" TextAlignment="Center" Margin="36,4,36,0" LineHeight="19"/>
          <Button x:Name="BtnCancel" Style="{StaticResource Solid}" Content="{DynamicResource s_x_cancel}" HorizontalAlignment="Center"
                  Margin="0,14,0,0" Visibility="Collapsed"/>
          <Button x:Name="BtnEndWake" Style="{StaticResource Ghost}" Content="{DynamicResource s_x_wakeoff}" HorizontalAlignment="Center"
                  Padding="20,8" Margin="0,14,0,0" Visibility="Collapsed"/>

          <UniformGrid x:Name="MeterPanel" Columns="4" Margin="18,20,18,0">
            <StackPanel x:Name="CpuBox" Margin="4,0,4,0" Background="Transparent">
              <TextBlock Text="CPU" FontSize="11.5" Foreground="{DynamicResource C_677084}"/>
              <TextBlock x:Name="CpuLoad" Text="-" FontSize="15" FontWeight="SemiBold" Margin="0,1,0,0"/>
              <Border Height="4" CornerRadius="2" Background="{DynamicResource C_E3E7EE}" Margin="0,5,0,0">
                <Border x:Name="CpuBar" CornerRadius="2" Background="{DynamicResource C_7C879B}" RenderTransformOrigin="0,0.5">
                  <Border.RenderTransform><ScaleTransform ScaleX="0"/></Border.RenderTransform>
                </Border>
              </Border>
            </StackPanel>
            <StackPanel x:Name="RamBox" Margin="4,0,4,0" Background="Transparent">
              <TextBlock Text="{DynamicResource s_x_memory}" FontSize="11.5" Foreground="{DynamicResource C_677084}"/>
              <TextBlock x:Name="RamLoad" Text="-" FontSize="15" FontWeight="SemiBold" Margin="0,1,0,0"/>
              <Border Height="4" CornerRadius="2" Background="{DynamicResource C_E3E7EE}" Margin="0,5,0,0">
                <Border x:Name="RamBar" CornerRadius="2" Background="{DynamicResource C_7C879B}" RenderTransformOrigin="0,0.5">
                  <Border.RenderTransform><ScaleTransform ScaleX="0"/></Border.RenderTransform>
                </Border>
              </Border>
            </StackPanel>
            <StackPanel x:Name="GpuBox" Margin="4,0,4,0" Background="Transparent">
              <TextBlock Text="GPU" FontSize="11.5" Foreground="{DynamicResource C_677084}"/>
              <TextBlock x:Name="GpuLoad" Text="-" FontSize="15" FontWeight="SemiBold" Margin="0,1,0,0"/>
              <Border Height="4" CornerRadius="2" Background="{DynamicResource C_E3E7EE}" Margin="0,5,0,0">
                <Border x:Name="GpuBar" CornerRadius="2" Background="{DynamicResource C_7C879B}" RenderTransformOrigin="0,0.5">
                  <Border.RenderTransform><ScaleTransform ScaleX="0"/></Border.RenderTransform>
                </Border>
              </Border>
            </StackPanel>
            <StackPanel x:Name="NetBox" Margin="4,0,4,0" Background="Transparent">
              <TextBlock Text="{DynamicResource s_x_network}" FontSize="11.5" Foreground="{DynamicResource C_677084}"/>
              <TextBlock x:Name="NetLoad" Text="-" FontSize="15" FontWeight="SemiBold" Margin="0,1,0,0"/>
              <Border Height="4" CornerRadius="2" Background="{DynamicResource C_E3E7EE}" Margin="0,5,0,0">
                <Border x:Name="NetBar" CornerRadius="2" Background="{DynamicResource C_7C879B}" RenderTransformOrigin="0,0.5">
                  <Border.RenderTransform><ScaleTransform ScaleX="0"/></Border.RenderTransform>
                </Border>
              </Border>
            </StackPanel>
          </UniformGrid>

          <Grid Margin="22,20,22,0">
            <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <StackPanel Orientation="Horizontal" VerticalAlignment="Bottom">
              <Viewbox Width="16" Height="16"><Canvas Width="24" Height="24"><Path Data="M2.5,12 C5,7 8.5,5 12,5 C15.5,5 19,7 21.5,12 C19,17 15.5,19 12,19 C8.5,19 5,17 2.5,12 Z M9.5,12 A2.5,2.5 0 1 1 14.5,12 A2.5,2.5 0 1 1 9.5,12 Z" Stroke="{DynamicResource C_677084}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox>
              <TextBlock Text="{DynamicResource s_x_watched}" FontSize="12" Foreground="{DynamicResource C_677084}" Margin="6,0,0,0" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>
            </StackPanel>
            <Button x:Name="BtnManage" Grid.Column="1" Style="{StaticResource Link}" Content="{DynamicResource s_x_manage}" HorizontalAlignment="Right" Margin="12,0,0,0" VerticalAlignment="Bottom"/>
          </Grid>
          <Border Background="{DynamicResource C_FFFFFF}" BorderBrush="{DynamicResource C_E3E7EE}" BorderThickness="1" CornerRadius="12" Margin="22,8,22,0">
            <ScrollViewer MaxHeight="152" VerticalScrollBarVisibility="Auto">
              <StackPanel x:Name="AgentList" Margin="14,6,14,6"/>
            </ScrollViewer>
          </Border>

          <CheckBox x:Name="SwAuto" Style="{StaticResource Switch}" Margin="22,22,22,0">
            <TextBlock Text="{DynamicResource s_x_whenDone}" FontWeight="SemiBold" TextWrapping="Wrap"/>
          </CheckBox>
          <StackPanel x:Name="AutoPanel" Margin="22,12,22,0">
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="58"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="58"/>
              </Grid.ColumnDefinitions>
              <StackPanel Grid.Column="0">
                <Canvas HorizontalAlignment="Center" Width="24" Height="24"><Path Data="M12,3 C12.6,8.2 15.8,11.4 21,12 C15.8,12.6 12.6,15.8 12,21 C11.4,15.8 8.2,12.6 3,12 C8.2,11.4 11.4,8.2 12,3 Z" Stroke="{DynamicResource C_E99A2C}" StrokeThickness="1.7" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas>
                <TextBlock Text="{DynamicResource s_x_workEnd}" FontSize="11.5" Foreground="{DynamicResource C_677084}" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center" Margin="0,2,0,0"/>
              </StackPanel>
              <Rectangle Grid.Column="1" Height="2" RadiusX="1" RadiusY="1" Fill="{DynamicResource C_D3D8E1}" VerticalAlignment="Top" Margin="2,11,2,0"/>
              <Border Grid.Column="1" HorizontalAlignment="Center" VerticalAlignment="Top" Margin="0,-4,0,0" Background="{DynamicResource C_FFFFFF}"
                      BorderBrush="{DynamicResource C_DDE2EA}" BorderThickness="1" CornerRadius="16" Padding="3" ToolTip="{DynamicResource s_x_waitTip}">
                <StackPanel Orientation="Horizontal">
                  <Button x:Name="IdleMinus" Style="{StaticResource Round}" Content="&#xE738;" AutomationProperties.Name="{DynamicResource s_x_decrease}"/>
                  <TextBlock x:Name="IdleVal" Text="" Width="52" TextAlignment="Center" VerticalAlignment="Center" FontWeight="SemiBold"/>
                  <Button x:Name="IdlePlus" Style="{StaticResource Round}" Content="&#xE710;" AutomationProperties.Name="{DynamicResource s_x_increase}"/>
                </StackPanel>
              </Border>
              <StackPanel Grid.Column="2">
                <Canvas HorizontalAlignment="Center" Width="24" Height="24"><Path x:Name="FlowIcon" Stroke="{DynamicResource C_5566D4}" StrokeThickness="1.7" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas>
                <TextBlock x:Name="FlowText" Text="{DynamicResource s_act_word_2}" FontSize="11.5" Foreground="{DynamicResource C_677084}" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center" Margin="0,2,0,0"/>
              </StackPanel>
            </Grid>
            <Border Background="{DynamicResource C_E8EBF2}" CornerRadius="12" Padding="4" Margin="0,14,0,0">
              <UniformGrid Columns="4">
                <RadioButton x:Name="RbScreen" GroupName="act" Style="{StaticResource Tile}">
                  <StackPanel><Viewbox Width="22" Height="22" HorizontalAlignment="Center"><Canvas Width="24" Height="24"><Path Data="M3.5,5 H20.5 V16 H3.5 Z M9,20 H15 M12,16 V20 M3,3.5 L21,18.5" Stroke="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=RadioButton}}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox><TextBlock Text="{DynamicResource s_act_word_1}" FontSize="12" Margin="0,4,0,0" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center"/></StackPanel>
                </RadioButton>
                <RadioButton x:Name="RbSleep" GroupName="act" Style="{StaticResource Tile}">
                  <StackPanel><Viewbox Width="22" Height="22" HorizontalAlignment="Center"><Canvas Width="24" Height="24"><Path Data="M19.5,14.8 A8,8 0 1 1 9.2,4.5 A6.3,6.3 0 0 0 19.5,14.8 Z" Stroke="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=RadioButton}}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox><TextBlock Text="{DynamicResource s_act_word_2}" FontSize="12" Margin="0,4,0,0" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center"/></StackPanel>
                </RadioButton>
                <RadioButton x:Name="RbHib" GroupName="act" Style="{StaticResource Tile}">
                  <StackPanel><Viewbox Width="22" Height="22" HorizontalAlignment="Center"><Canvas Width="24" Height="24"><Path Data="M17.5,16 A7.2,7.2 0 1 1 8.3,6.8 A5.6,5.6 0 0 0 17.5,16 Z M14,3 H19 L14,8.5 H19" Stroke="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=RadioButton}}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox><TextBlock Text="{DynamicResource s_act_word_4}" FontSize="12" Margin="0,4,0,0" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center"/></StackPanel>
                </RadioButton>
                <RadioButton x:Name="RbShut" GroupName="act" Style="{StaticResource Tile}">
                  <StackPanel><Viewbox Width="22" Height="22" HorizontalAlignment="Center"><Canvas Width="24" Height="24"><Path Data="M12,3 V11 M7,6.4 A7.6,7.6 0 1 0 17,6.4" Stroke="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=RadioButton}}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox><TextBlock Text="{DynamicResource s_act_word_3}" FontSize="12" Margin="0,4,0,0" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center"/></StackPanel>
                </RadioButton>
              </UniformGrid>
            </Border>
          </StackPanel>

          <Grid Margin="22,22,22,0">
            <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Text="{DynamicResource s_x_rules}" FontWeight="SemiBold" VerticalAlignment="Center" Margin="0,0,12,0"/>
            <TextBlock Grid.Column="1" Text="{DynamicResource s_x_tapToggle}" Style="{StaticResource Hint}" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0"/>
          </Grid>
          <UniformGrid Columns="3" Margin="18,6,18,0">
            <CheckBox x:Name="ChAwake" Style="{StaticResource ChipLamp}" ToolTip="{DynamicResource s_x_chAwakeTip}">
              <StackPanel>
                <Canvas HorizontalAlignment="Center" Width="24" Height="24"><Path Data="M8,12 A4,4 0 1 1 16,12 A4,4 0 1 1 8,12 Z M12,2.5 V4.5 M12,19.5 V21.5 M2.5,12 H4.5 M19.5,12 H21.5 M5.3,5.3 L6.7,6.7 M17.3,17.3 L18.7,18.7 M5.3,18.7 L6.7,17.3 M17.3,6.7 L18.7,5.3" Stroke="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=CheckBox}}" StrokeThickness="1.7" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas>
                <TextBlock Text="{DynamicResource s_x_chAwake}" FontSize="12" FontWeight="SemiBold" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center" Margin="0,4,0,0"/>
                <TextBlock x:Name="ChAwakeVal" Text="" FontSize="11" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center" Foreground="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=CheckBox}}"/>
              </StackPanel>
            </CheckBox>
            <CheckBox x:Name="ChNet" Style="{StaticResource ChipLamp}" ToolTip="{DynamicResource s_x_chNetTip}">
              <StackPanel>
                <Canvas HorizontalAlignment="Center" Width="24" Height="24"><Path Data="M12,3.5 V14 M7.5,9.8 L12,14.3 L16.5,9.8 M4.5,16.5 V20 H19.5 V16.5" Stroke="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=CheckBox}}" StrokeThickness="1.7" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas>
                <TextBlock Text="{DynamicResource s_x_download}" FontSize="12" FontWeight="SemiBold" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center" Margin="0,4,0,0"/>
                <TextBlock x:Name="ChNetVal" Text="" FontSize="11" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center" Foreground="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=CheckBox}}"/>
              </StackPanel>
            </CheckBox>
            <CheckBox x:Name="ChAway" Style="{StaticResource ChipMoon}" ToolTip="{DynamicResource s_x_chAwayTip}">
              <StackPanel>
                <Canvas HorizontalAlignment="Center" Width="24" Height="24"><Path Data="M9,7.5 A3,3 0 1 1 15,7.5 A3,3 0 1 1 9,7.5 Z M5.5,20 A6.5,6.5 0 0 1 18.5,20" Stroke="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=CheckBox}}" StrokeThickness="1.7" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas>
                <TextBlock Text="{DynamicResource s_x_away}" FontSize="12" FontWeight="SemiBold" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center" Margin="0,4,0,0"/>
                <TextBlock x:Name="ChAwayVal" Text="" FontSize="11" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center" Foreground="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=CheckBox}}"/>
              </StackPanel>
            </CheckBox>
            <CheckBox x:Name="ChDeadline" Style="{StaticResource ChipMoon}" ToolTip="{DynamicResource s_x_chDeadlineTip}">
              <StackPanel>
                <Canvas HorizontalAlignment="Center" Width="24" Height="24"><Path Data="M3.5,12 A8.5,8.5 0 1 1 20.5,12 A8.5,8.5 0 1 1 3.5,12 Z M12,7 V12 L15.5,14" Stroke="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=CheckBox}}" StrokeThickness="1.7" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas>
                <TextBlock Text="{DynamicResource s_x_daily}" FontSize="12" FontWeight="SemiBold" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center" Margin="0,4,0,0"/>
                <TextBlock x:Name="ChDeadlineVal" Text="" FontSize="11" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center" Foreground="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=CheckBox}}"/>
              </StackPanel>
            </CheckBox>
            <CheckBox x:Name="ChLock" Style="{StaticResource ChipInk}" ToolTip="{DynamicResource s_x_chLockTip}">
              <StackPanel>
                <Canvas HorizontalAlignment="Center" Width="24" Height="24"><Path Data="M6,11 H18 V20.5 H6 Z M8.5,11 V8 A3.5,3.5 0 0 1 15.5,8 V11" Stroke="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=CheckBox}}" StrokeThickness="1.7" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas>
                <TextBlock Text="{DynamicResource s_x_lock}" FontSize="12" FontWeight="SemiBold" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center" Margin="0,4,0,0"/>
                <TextBlock x:Name="ChLockVal" Text="" FontSize="11" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center" Foreground="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=CheckBox}}"/>
              </StackPanel>
            </CheckBox>
            <CheckBox x:Name="ChPush" Style="{StaticResource ChipInk}" ToolTip="{DynamicResource s_x_chPushTip}">
              <StackPanel>
                <Canvas HorizontalAlignment="Center" Width="24" Height="24"><Path Data="M8.5,3 H15.5 A1.5,1.5 0 0 1 17,4.5 V19.5 A1.5,1.5 0 0 1 15.5,21 H8.5 A1.5,1.5 0 0 1 7,19.5 V4.5 A1.5,1.5 0 0 1 8.5,3 Z M11,18 H13" Stroke="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=CheckBox}}" StrokeThickness="1.7" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas>
                <TextBlock Text="{DynamicResource s_x_phone}" FontSize="12" FontWeight="SemiBold" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center" Margin="0,4,0,0"/>
                <TextBlock x:Name="ChPushVal" Text="" FontSize="11" HorizontalAlignment="Center" TextWrapping="Wrap" TextAlignment="Center" Foreground="{Binding BorderBrush, RelativeSource={RelativeSource AncestorType=CheckBox}}"/>
              </StackPanel>
            </CheckBox>
          </UniformGrid>
        </StackPanel>

        <!-- 감시 대상 화면 -->
        <StackPanel x:Name="TargetsView" Visibility="Collapsed" Margin="22,0,22,0">
          <TextBlock Text="{DynamicResource s_x_targetsIntro}"
                     Style="{StaticResource Hint}" Margin="0,4,0,0"/>
          <Border Background="{DynamicResource C_FFFFFF}" BorderBrush="{DynamicResource C_E3E7EE}" BorderThickness="1" CornerRadius="12" Margin="0,10,0,0">
            <ScrollViewer MaxHeight="280" VerticalScrollBarVisibility="Auto">
              <StackPanel x:Name="TargetList" Margin="14,4,10,4"/>
            </ScrollViewer>
          </Border>
          <Button x:Name="BtnPickToggle" Style="{StaticResource Ghost}" Content="{DynamicResource s_x_addRunning}" Margin="0,12,0,0"/>
          <StackPanel x:Name="PickerPanel" Visibility="Collapsed" Margin="0,12,0,0">
            <TextBlock Text="{DynamicResource s_x_findByName}" FontSize="12" Foreground="{DynamicResource C_677084}"/>
            <TextBox x:Name="TxtSearch" Style="{StaticResource Field}" Margin="0,6,0,0"/>
            <Border BorderBrush="{DynamicResource C_E3E7EE}" BorderThickness="1" CornerRadius="10" Background="{DynamicResource C_FFFFFF}" Margin="0,8,0,0">
              <ListBox x:Name="LstProcs" Foreground="{DynamicResource C_1F2633}" Height="168" BorderThickness="0" Background="Transparent" Margin="4"
                       ItemContainerStyle="{StaticResource PickItem}" ScrollViewer.HorizontalScrollBarVisibility="Disabled"/>
            </Border>
            <Grid Margin="0,8,0,0">
              <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
              <TextBlock x:Name="PickHint" Text="{DynamicResource s_x_pickHint}" Style="{StaticResource Hint}"
                         VerticalAlignment="Center" Margin="0,0,12,0"/>
              <Button x:Name="BtnPickAdd" Grid.Column="1" VerticalAlignment="Center" Style="{StaticResource Ghost}" Content="{DynamicResource s_x_add}" HorizontalAlignment="Right" Padding="22,7"/>
            </Grid>
          </StackPanel>
        </StackPanel>

        <!-- 설정 화면 -->
        <ScrollViewer x:Name="SettingsView" Visibility="Collapsed" MaxHeight="640" VerticalScrollBarVisibility="Auto">
        <StackPanel Margin="22,0,14,6">
          <ContentControl Margin="0,6,0,0" Focusable="False" Foreground="{DynamicResource C_1F2633}">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border Width="32" Height="32" CornerRadius="9" Background="{DynamicResource C_ECEEF2}" VerticalAlignment="Center"><Viewbox Width="20" Height="20" HorizontalAlignment="Center"><Canvas Width="24" Height="24"><Path Data="M3.5,12 A8.5,8.5 0 1 1 20.5,12 A8.5,8.5 0 1 1 3.5,12 Z M3.5,12 H20.5 M12,3.5 C9,6.5 9,17.5 12,20.5 C15,17.5 15,6.5 12,3.5 Z" Stroke="{DynamicResource C_1F2633}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox></Border>
              <StackPanel Grid.Column="1" Margin="12,0,0,0" VerticalAlignment="Center">
                <TextBlock Text="{DynamicResource s_lang_title}" FontWeight="SemiBold" TextWrapping="Wrap"/>
                <TextBlock Text="{DynamicResource s_lang_hint}" Style="{StaticResource Hint}"/>
              </StackPanel>
            </Grid>
          </ContentControl>
          <Grid Margin="44,10,0,0">
            <Button x:Name="BtnLang" Style="{StaticResource Ghost}" HorizontalAlignment="Left" Padding="14,8" AutomationProperties.Name="Language">
              <StackPanel Orientation="Horizontal">
                <TextBlock x:Name="LangCurrent" Text="English (en)" VerticalAlignment="Center" FontWeight="SemiBold"/>
                <TextBlock Text="&#xE70D;" FontFamily="Segoe MDL2 Assets" FontSize="10" Margin="14,1,0,0" VerticalAlignment="Center" Foreground="{DynamicResource C_677084}"/>
              </StackPanel>
            </Button>
            <Popup x:Name="LangPop" PlacementTarget="{Binding ElementName=BtnLang}" Placement="Bottom" StaysOpen="False"
                   AllowsTransparency="True" PopupAnimation="Fade">
              <Border Background="{DynamicResource C_FFFFFF}" BorderBrush="{DynamicResource C_DDE2EA}" BorderThickness="1"
                      CornerRadius="12" Padding="6" Margin="0,4,10,12" MinWidth="220">
                <Border.Effect>
                  <DropShadowEffect BlurRadius="16" ShadowDepth="2" Direction="270" Opacity="0.18" Color="#1F2633"/>
                </Border.Effect>
                <ScrollViewer MaxHeight="320" VerticalScrollBarVisibility="Auto">
                  <StackPanel x:Name="LangList"/>
                </ScrollViewer>
              </Border>
            </Popup>
          </Grid>
          <ContentControl Margin="0,16,0,0" Focusable="False" Foreground="{DynamicResource C_1F2633}">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border Width="32" Height="32" CornerRadius="9" Background="{DynamicResource C_ECEEF2}" VerticalAlignment="Center"><Viewbox Width="20" Height="20" HorizontalAlignment="Center"><Canvas Width="24" Height="24"><Path Data="M3.5,12 A8.5,8.5 0 1 1 20.5,12 A8.5,8.5 0 1 1 3.5,12 Z M12,3.5 V20.5 M12,7 H16.5 M12,11 H19.5 M12,15 H18" Stroke="{DynamicResource C_1F2633}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox></Border>
              <StackPanel Grid.Column="1" Margin="12,0,0,0" VerticalAlignment="Center">
                <TextBlock Text="{DynamicResource s_x_appearance}" FontWeight="SemiBold" TextWrapping="Wrap"/>
                <TextBlock Text="{DynamicResource s_x_appearanceHint}" Style="{StaticResource Hint}"/>
              </StackPanel>
            </Grid>
          </ContentControl>
          <Border Background="{DynamicResource C_E8EBF2}" CornerRadius="10" Padding="3" Margin="44,10,0,0">
            <UniformGrid Columns="3">
              <RadioButton x:Name="RbThemeLight" GroupName="theme" Style="{StaticResource Segment}" Content="{DynamicResource s_theme_light}"/>
              <RadioButton x:Name="RbThemeDark" GroupName="theme" Style="{StaticResource Segment}" Content="{DynamicResource s_theme_dark}"/>
              <RadioButton x:Name="RbThemeSystem" GroupName="theme" Style="{StaticResource Segment}" Content="{DynamicResource s_theme_system}"/>
            </UniformGrid>
          </Border>
          <CheckBox x:Name="SwAwake" Style="{StaticResource Switch}" Margin="0,22,0,0">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border Width="32" Height="32" CornerRadius="9" Background="{DynamicResource C_FCEFD9}" VerticalAlignment="Center"><Viewbox Width="20" Height="20" HorizontalAlignment="Center"><Canvas Width="24" Height="24"><Path Data="M8,12 A4,4 0 1 1 16,12 A4,4 0 1 1 8,12 Z M12,2.5 V4.5 M12,19.5 V21.5 M2.5,12 H4.5 M19.5,12 H21.5 M5.3,5.3 L6.7,6.7 M17.3,17.3 L18.7,18.7 M5.3,18.7 L6.7,17.3 M17.3,6.7 L18.7,5.3" Stroke="{DynamicResource C_E99A2C}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox></Border>
              <StackPanel Grid.Column="1" Margin="12,0,0,0" VerticalAlignment="Center">
                <TextBlock Text="{DynamicResource s_x_sAwake}" FontWeight="SemiBold" TextWrapping="Wrap"/>
                <TextBlock Text="{DynamicResource s_x_sAwakeHint}" Style="{StaticResource Hint}"/>
              </StackPanel>
            </Grid>
          </CheckBox>
          <CheckBox x:Name="SwDisplay" Style="{StaticResource Switch}" Margin="44,10,0,0">
            <StackPanel><TextBlock Text="{DynamicResource s_x_display}" TextWrapping="Wrap"/><TextBlock Text="{DynamicResource s_x_displayHint}" Style="{StaticResource Hint}"/></StackPanel>
          </CheckBox>

          <CheckBox x:Name="SwNet" Style="{StaticResource Switch}" Margin="0,22,0,0">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border Width="32" Height="32" CornerRadius="9" Background="{DynamicResource C_FCEFD9}" VerticalAlignment="Center"><Viewbox Width="20" Height="20" HorizontalAlignment="Center"><Canvas Width="24" Height="24"><Path Data="M12,3.5 V14 M7.5,9.8 L12,14.3 L16.5,9.8 M4.5,16.5 V20 H19.5 V16.5" Stroke="{DynamicResource C_E99A2C}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox></Border>
              <StackPanel Grid.Column="1" Margin="12,0,0,0" VerticalAlignment="Center">
                <TextBlock Text="{DynamicResource s_x_download}" FontWeight="SemiBold" TextWrapping="Wrap"/>
                <TextBlock Text="{DynamicResource s_x_sNetHint}" Style="{StaticResource Hint}"/>
              </StackPanel>
            </Grid>
          </CheckBox>
          <StackPanel x:Name="NetRow">
          <Grid Margin="44,10,0,0">
            <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Text="{DynamicResource s_x_netSpeed}" VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,12,0"/>
            <StackPanel Grid.Column="1" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
              <Button x:Name="NetThMinus" Style="{StaticResource Step}" Content="&#xE738;" AutomationProperties.Name="{DynamicResource s_x_decrease}"/>
              <TextBlock x:Name="NetThVal" Text="1 MB/s" Width="72" TextAlignment="Center" VerticalAlignment="Center" FontWeight="SemiBold"/>
              <Button x:Name="NetThPlus" Style="{StaticResource Step}" Content="&#xE710;" AutomationProperties.Name="{DynamicResource s_x_increase}"/>
            </StackPanel>
          </Grid>
          </StackPanel>

          <ContentControl Margin="0,22,0,0" Focusable="False" Foreground="{DynamicResource C_1F2633}">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border Width="32" Height="32" CornerRadius="9" Background="{DynamicResource C_E6E9FA}" VerticalAlignment="Center"><Viewbox Width="20" Height="20" HorizontalAlignment="Center"><Canvas Width="24" Height="24"><Path Data="M12,3 C12.6,8.2 15.8,11.4 21,12 C15.8,12.6 12.6,15.8 12,21 C11.4,15.8 8.2,12.6 3,12 C8.2,11.4 11.4,8.2 12,3 Z" Stroke="{DynamicResource C_5566D4}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox></Border>
              <StackPanel Grid.Column="1" Margin="12,0,0,0" VerticalAlignment="Center">
                <TextBlock Text="{DynamicResource s_x_sAfter}" FontWeight="SemiBold" TextWrapping="Wrap"/>
                <TextBlock Text="{DynamicResource s_x_sAfterHint}" Style="{StaticResource Hint}"/>
              </StackPanel>
            </Grid>
          </ContentControl>
          <CheckBox x:Name="SwUser" Style="{StaticResource Switch}" Margin="44,10,0,0">
            <StackPanel><TextBlock Text="{DynamicResource s_x_user}" TextWrapping="Wrap"/><TextBlock Text="{DynamicResource s_x_userHint}" Style="{StaticResource Hint}"/></StackPanel>
          </CheckBox>

          <CheckBox x:Name="SwIdle" Style="{StaticResource Switch}" Margin="0,22,0,0">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border Width="32" Height="32" CornerRadius="9" Background="{DynamicResource C_E6E9FA}" VerticalAlignment="Center"><Viewbox Width="20" Height="20" HorizontalAlignment="Center"><Canvas Width="24" Height="24"><Path Data="M9,7.5 A3,3 0 1 1 15,7.5 A3,3 0 1 1 9,7.5 Z M5.5,20 A6.5,6.5 0 0 1 18.5,20" Stroke="{DynamicResource C_5566D4}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox></Border>
              <StackPanel Grid.Column="1" Margin="12,0,0,0" VerticalAlignment="Center">
                <TextBlock Text="{DynamicResource s_x_away}" FontWeight="SemiBold" TextWrapping="Wrap"/>
                <TextBlock x:Name="IdleSleepHint" Text="" Style="{StaticResource Hint}"/>
              </StackPanel>
            </Grid>
          </CheckBox>
          <Grid Margin="44,10,0,0">
            <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Text="{DynamicResource s_x_idleTime}" VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,12,0"/>
            <StackPanel Grid.Column="1" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
              <Button x:Name="AwayMinus" Style="{StaticResource Step}" Content="&#xE738;" AutomationProperties.Name="{DynamicResource s_x_decrease}"/>
              <TextBlock x:Name="AwayVal" Text="{DynamicResource s_x_30m}" Width="58" TextAlignment="Center" VerticalAlignment="Center" FontWeight="SemiBold"/>
              <Button x:Name="AwayPlus" Style="{StaticResource Step}" Content="&#xE710;" AutomationProperties.Name="{DynamicResource s_x_increase}"/>
            </StackPanel>
          </Grid>
          <Border Background="{DynamicResource C_E8EBF2}" CornerRadius="10" Padding="3" Margin="44,10,0,0">
            <UniformGrid Columns="3"><RadioButton x:Name="RbAwaySleep" GroupName="away" Style="{StaticResource Segment}" Content="{DynamicResource s_act_word_2}"/><RadioButton x:Name="RbAwayHib" GroupName="away" Style="{StaticResource Segment}" Content="{DynamicResource s_act_word_4}"/><RadioButton x:Name="RbAwayShut" GroupName="away" Style="{StaticResource Segment}" Content="{DynamicResource s_act_word_3}"/></UniformGrid>
          </Border>
          <TextBlock Text="{DynamicResource s_x_awayHint}" Style="{StaticResource Hint}" Margin="44,8,0,0"/>

          <CheckBox x:Name="SwDeadline" Style="{StaticResource Switch}" Margin="0,22,0,0">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border Width="32" Height="32" CornerRadius="9" Background="{DynamicResource C_E6E9FA}" VerticalAlignment="Center"><Viewbox Width="20" Height="20" HorizontalAlignment="Center"><Canvas Width="24" Height="24"><Path Data="M3.5,12 A8.5,8.5 0 1 1 20.5,12 A8.5,8.5 0 1 1 3.5,12 Z M12,7 V12 L15.5,14" Stroke="{DynamicResource C_5566D4}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox></Border>
              <StackPanel Grid.Column="1" Margin="12,0,0,0" VerticalAlignment="Center">
                <TextBlock Text="{DynamicResource s_x_daily}" FontWeight="SemiBold" TextWrapping="Wrap"/>
                <TextBlock Text="{DynamicResource s_x_dailyHint}" Style="{StaticResource Hint}"/>
              </StackPanel>
            </Grid>
          </CheckBox>
          <StackPanel x:Name="DeadlinePanel">
          <Grid Margin="44,10,0,0">
            <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Text="{DynamicResource s_x_time}" VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,12,0"/>
            <StackPanel Grid.Column="1" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
              <Button x:Name="DeadlineMinus" Style="{StaticResource Step}" Content="&#xE738;" AutomationProperties.Name="{DynamicResource s_x_decrease}"/>
              <TextBlock x:Name="DeadlineVal" Text="02:00" Width="58" TextAlignment="Center" VerticalAlignment="Center" FontWeight="SemiBold"/>
              <Button x:Name="DeadlinePlus" Style="{StaticResource Step}" Content="&#xE710;" AutomationProperties.Name="{DynamicResource s_x_increase}"/>
            </StackPanel>
          </Grid>
          <Border Background="{DynamicResource C_E8EBF2}" CornerRadius="10" Padding="3" Margin="44,10,0,0">
            <UniformGrid Columns="3"><RadioButton x:Name="RbDlSleep" GroupName="dl" Style="{StaticResource Segment}" Content="{DynamicResource s_act_word_2}"/><RadioButton x:Name="RbDlHib" GroupName="dl" Style="{StaticResource Segment}" Content="{DynamicResource s_act_word_4}"/><RadioButton x:Name="RbDlShut" GroupName="dl" Style="{StaticResource Segment}" Content="{DynamicResource s_act_word_3}"/></UniformGrid>
          </Border>
          <CheckBox x:Name="SwDeadlineWait" Style="{StaticResource Switch}" Margin="44,10,0,0">
            <StackPanel><TextBlock Text="{DynamicResource s_x_dlWait}" TextWrapping="Wrap"/><TextBlock Text="{DynamicResource s_x_dlWaitHint}" Style="{StaticResource Hint}"/></StackPanel>
          </CheckBox>
          </StackPanel>

          <CheckBox x:Name="SwQuiet" Style="{StaticResource Switch}" Margin="0,22,0,0">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border Width="32" Height="32" CornerRadius="9" Background="{DynamicResource C_ECEEF2}" VerticalAlignment="Center"><Viewbox Width="20" Height="20" HorizontalAlignment="Center"><Canvas Width="24" Height="24"><Path Data="M3.5,12 A8.5,8.5 0 1 1 20.5,12 A8.5,8.5 0 1 1 3.5,12 Z M10,9 V15 M14,9 V15" Stroke="{DynamicResource C_1F2633}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox></Border>
              <StackPanel Grid.Column="1" Margin="12,0,0,0" VerticalAlignment="Center">
                <TextBlock Text="{DynamicResource s_x_quiet}" FontWeight="SemiBold" TextWrapping="Wrap"/>
                <TextBlock Text="{DynamicResource s_x_quietHint}" Style="{StaticResource Hint}"/>
              </StackPanel>
            </Grid>
          </CheckBox>
          <StackPanel x:Name="QuietPanel">
          <Grid Margin="44,10,0,0">
            <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Text="{DynamicResource s_x_from}" VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,12,0"/>
            <StackPanel Grid.Column="1" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
              <Button x:Name="QuietFromMinus" Style="{StaticResource Step}" Content="&#xE738;" AutomationProperties.Name="{DynamicResource s_x_decrease}"/>
              <TextBlock x:Name="QuietFromVal" Text="09:00" Width="58" TextAlignment="Center" VerticalAlignment="Center" FontWeight="SemiBold"/>
              <Button x:Name="QuietFromPlus" Style="{StaticResource Step}" Content="&#xE710;" AutomationProperties.Name="{DynamicResource s_x_increase}"/>
            </StackPanel>
          </Grid>
          <Grid Margin="44,10,0,0">
            <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Text="{DynamicResource s_x_to}" VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,12,0"/>
            <StackPanel Grid.Column="1" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
              <Button x:Name="QuietToMinus" Style="{StaticResource Step}" Content="&#xE738;" AutomationProperties.Name="{DynamicResource s_x_decrease}"/>
              <TextBlock x:Name="QuietToVal" Text="18:00" Width="58" TextAlignment="Center" VerticalAlignment="Center" FontWeight="SemiBold"/>
              <Button x:Name="QuietToPlus" Style="{StaticResource Step}" Content="&#xE710;" AutomationProperties.Name="{DynamicResource s_x_increase}"/>
            </StackPanel>
          </Grid>
          </StackPanel>

          <CheckBox x:Name="SwLock" Style="{StaticResource Switch}" Margin="0,22,0,0">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border Width="32" Height="32" CornerRadius="9" Background="{DynamicResource C_ECEEF2}" VerticalAlignment="Center"><Viewbox Width="20" Height="20" HorizontalAlignment="Center"><Canvas Width="24" Height="24"><Path Data="M6,11 H18 V20.5 H6 Z M8.5,11 V8 A3.5,3.5 0 0 1 15.5,8 V11" Stroke="{DynamicResource C_1F2633}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox></Border>
              <StackPanel Grid.Column="1" Margin="12,0,0,0" VerticalAlignment="Center">
                <TextBlock Text="{DynamicResource s_x_lock}" FontWeight="SemiBold" TextWrapping="Wrap"/>
                <TextBlock Text="{DynamicResource s_x_chLockTip}" Style="{StaticResource Hint}"/>
              </StackPanel>
            </Grid>
          </CheckBox>
          <StackPanel x:Name="LockPanel">
          <Grid Margin="44,10,0,0">
            <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Text="{DynamicResource s_x_awayFor}" VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,12,0"/>
            <StackPanel Grid.Column="1" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
              <Button x:Name="LockMinus" Style="{StaticResource Step}" Content="&#xE738;" AutomationProperties.Name="{DynamicResource s_x_decrease}"/>
              <TextBlock x:Name="LockVal" Text="" Width="58" TextAlignment="Center" VerticalAlignment="Center" FontWeight="SemiBold"/>
              <Button x:Name="LockPlus" Style="{StaticResource Step}" Content="&#xE710;" AutomationProperties.Name="{DynamicResource s_x_increase}"/>
            </StackPanel>
          </Grid>
          <CheckBox x:Name="SwLockScreen" Style="{StaticResource Switch}" Margin="44,10,0,0">
            <StackPanel><TextBlock Text="{DynamicResource s_x_lockScreen}" TextWrapping="Wrap"/></StackPanel>
          </CheckBox>
          </StackPanel>

          <CheckBox x:Name="SwPush" Style="{StaticResource Switch}" Margin="0,22,0,0">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border Width="32" Height="32" CornerRadius="9" Background="{DynamicResource C_ECEEF2}" VerticalAlignment="Center"><Viewbox Width="20" Height="20" HorizontalAlignment="Center"><Canvas Width="24" Height="24"><Path Data="M8.5,3 H15.5 A1.5,1.5 0 0 1 17,4.5 V19.5 A1.5,1.5 0 0 1 15.5,21 H8.5 A1.5,1.5 0 0 1 7,19.5 V4.5 A1.5,1.5 0 0 1 8.5,3 Z M11,18 H13" Stroke="{DynamicResource C_1F2633}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox></Border>
              <StackPanel Grid.Column="1" Margin="12,0,0,0" VerticalAlignment="Center">
                <TextBlock Text="{DynamicResource s_x_push}" FontWeight="SemiBold" TextWrapping="Wrap"/>
                <TextBlock Text="{DynamicResource s_x_pushHint}" Style="{StaticResource Hint}"/>
              </StackPanel>
            </Grid>
          </CheckBox>
          <StackPanel x:Name="PushPanel" Margin="44,10,0,0">
            <Border Background="{DynamicResource C_E8EBF2}" CornerRadius="10" Padding="3">
              <UniformGrid Columns="2">
                <RadioButton x:Name="RbPushTg" GroupName="push" Style="{StaticResource Segment}" Content="Telegram"/>
                <RadioButton x:Name="RbPushNtfy" GroupName="push" Style="{StaticResource Segment}" Content="ntfy"/>
              </UniformGrid>
            </Border>
            <StackPanel x:Name="TgPanel" Margin="0,12,0,0">
              <TextBlock Text="{DynamicResource s_x_tgSteps}" Style="{StaticResource Hint}" LineHeight="18"/>
              <TextBlock Text="{DynamicResource s_x_tgToken}" FontSize="12" Foreground="{DynamicResource C_677084}" Margin="0,12,0,0"/>
              <TextBox x:Name="TxtTgToken" Style="{StaticResource Field}" Margin="0,6,0,0"/>
              <TextBlock Text="{DynamicResource s_x_tgChat}" FontSize="12" Foreground="{DynamicResource C_677084}" Margin="0,10,0,0"/>
              <Grid Margin="0,6,0,0">
                <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                <TextBox x:Name="TxtTgChat" Style="{StaticResource Field}" Margin="0,0,8,0"/>
                <Button x:Name="BtnTgFind" Grid.Column="1" Style="{StaticResource Ghost}" Content="{DynamicResource s_x_tgFind}" Padding="16,6"/>
              </Grid>
              <TextBlock Text="{DynamicResource s_x_tgSecure}" Style="{StaticResource Hint}" Margin="0,6,0,0"/>
            </StackPanel>
            <StackPanel x:Name="NtfyPanel" Margin="0,12,0,0" Visibility="Collapsed">
            <TextBlock Text="{DynamicResource s_x_topic}" FontSize="12" Foreground="{DynamicResource C_677084}"/>
            <TextBox x:Name="TxtTopic" Style="{StaticResource Field}" Margin="0,6,0,0"/>
            <TextBlock Text="{DynamicResource s_x_topicHint}" Style="{StaticResource Hint}" Margin="0,4,0,0"/>
            <TextBlock Text="{DynamicResource s_x_server}" FontSize="12" Foreground="{DynamicResource C_677084}" Margin="0,10,0,0"/>
            <TextBox x:Name="TxtServer" Style="{StaticResource Field}" Margin="0,6,0,0"/>
            </StackPanel>
            <Grid Margin="0,10,0,0">
              <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
              <TextBlock x:Name="PushHint" Text="" Style="{StaticResource Hint}" VerticalAlignment="Center" Margin="0,0,12,0"/>
              <Button x:Name="BtnPushTest" Grid.Column="1" VerticalAlignment="Center" Style="{StaticResource Ghost}" Content="{DynamicResource s_x_sendTest}" HorizontalAlignment="Right" Padding="14,7"/>
            </Grid>
          </StackPanel>

          <ContentControl Margin="0,22,0,0" Focusable="False" Foreground="{DynamicResource C_1F2633}">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border Width="32" Height="32" CornerRadius="9" Background="{DynamicResource C_ECEEF2}" VerticalAlignment="Center"><Viewbox Width="20" Height="20" HorizontalAlignment="Center"><Canvas Width="24" Height="24"><Path Data="M2.5,12 C5,7 8.5,5 12,5 C15.5,5 19,7 21.5,12 C19,17 15.5,19 12,19 C8.5,19 5,17 2.5,12 Z M9.5,12 A2.5,2.5 0 1 1 14.5,12 A2.5,2.5 0 1 1 9.5,12 Z" Stroke="{DynamicResource C_1F2633}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox></Border>
              <StackPanel Grid.Column="1" Margin="12,0,0,0" VerticalAlignment="Center">
                <TextBlock Text="{DynamicResource s_x_detect}" FontWeight="SemiBold" TextWrapping="Wrap"/>
                <TextBlock Text="{DynamicResource s_x_detectHint}" Style="{StaticResource Hint}"/>
              </StackPanel>
            </Grid>
          </ContentControl>
          <CheckBox x:Name="SwGpu" Style="{StaticResource Switch}" Margin="44,10,0,0">
            <StackPanel><TextBlock Text="{DynamicResource s_x_gpu}" TextWrapping="Wrap"/><TextBlock x:Name="GpuHint" Text="{DynamicResource s_x_gpuHint}" Style="{StaticResource Hint}"/></StackPanel>
          </CheckBox>
          <Grid Margin="44,10,0,0">
            <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Text="{DynamicResource s_x_cpuTh}" VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,12,0"/>
            <StackPanel Grid.Column="1" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
              <Button x:Name="CpuMinus" Style="{StaticResource Step}" Content="&#xE738;" AutomationProperties.Name="{DynamicResource s_x_decrease}"/>
              <TextBlock x:Name="CpuVal" Text="5%" Width="58" TextAlignment="Center" VerticalAlignment="Center" FontWeight="SemiBold"/>
              <Button x:Name="CpuPlus" Style="{StaticResource Step}" Content="&#xE710;" AutomationProperties.Name="{DynamicResource s_x_increase}"/>
            </StackPanel>
          </Grid>
          <Grid Margin="44,10,0,0">
            <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Text="{DynamicResource s_x_grace}" VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,12,0"/>
            <StackPanel Grid.Column="1" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
              <Button x:Name="GraceMinus" Style="{StaticResource Step}" Content="&#xE738;" AutomationProperties.Name="{DynamicResource s_x_decrease}"/>
              <TextBlock x:Name="GraceVal" Text="" Width="58" TextAlignment="Center" VerticalAlignment="Center" FontWeight="SemiBold"/>
              <Button x:Name="GracePlus" Style="{StaticResource Step}" Content="&#xE710;" AutomationProperties.Name="{DynamicResource s_x_increase}"/>
            </StackPanel>
          </Grid>
          <TextBlock Text="{DynamicResource s_x_cpuHint}" Style="{StaticResource Hint}" Margin="44,8,0,0"/>

          <ContentControl Margin="0,22,0,0" Focusable="False" Foreground="{DynamicResource C_1F2633}">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border Width="32" Height="32" CornerRadius="9" Background="{DynamicResource C_ECEEF2}" VerticalAlignment="Center"><Viewbox Width="20" Height="20" HorizontalAlignment="Center"><Canvas Width="24" Height="24"><Path Data="M4,7 H14 M18,7 H20 M4,17 H6 M10,17 H20 M14,5 V9 M18,5 V9 M6,15 V19 M10,15 V19" Stroke="{DynamicResource C_1F2633}" StrokeThickness="1.8" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox></Border>
              <StackPanel Grid.Column="1" Margin="12,0,0,0" VerticalAlignment="Center">
                <TextBlock Text="{DynamicResource s_x_display2}" FontWeight="SemiBold" TextWrapping="Wrap"/>
                </StackPanel>
            </Grid>
          </ContentControl>
          <CheckBox x:Name="SwNotify" Style="{StaticResource Switch}" Margin="44,10,0,0">
            <StackPanel><TextBlock Text="{DynamicResource s_x_notify}" TextWrapping="Wrap"/><TextBlock Text="{DynamicResource s_x_notifyHint}" Style="{StaticResource Hint}"/></StackPanel>
          </CheckBox>
          <CheckBox x:Name="SwMeters" Style="{StaticResource Switch}" Margin="44,10,0,0">
            <StackPanel><TextBlock Text="{DynamicResource s_x_meters}" TextWrapping="Wrap"/><TextBlock Text="{DynamicResource s_x_metersHint}" Style="{StaticResource Hint}"/></StackPanel>
          </CheckBox>
          <CheckBox x:Name="SwStartup" Style="{StaticResource Switch}" Margin="44,10,0,0">
            <StackPanel><TextBlock Text="{DynamicResource s_x_startup}" TextWrapping="Wrap"/><TextBlock Text="{DynamicResource s_x_startupHint}" Style="{StaticResource Hint}"/></StackPanel>
          </CheckBox>
        </StackPanel>
        </ScrollViewer>

        <TextBlock x:Name="Footer" FontSize="11.5" Foreground="{DynamicResource C_9AA2B1}" TextWrapping="Wrap" Margin="22,16,22,16"/>
      </StackPanel>
    </Border>
  </Grid>
</Window>
'@

$window = [Windows.Markup.XamlReader]::Parse($xaml)
$ui = @{}
foreach ($m in [regex]::Matches($xaml, 'x:Name="([A-Za-z0-9]+)"')) {
    $elName = $m.Groups[1].Value
    $el = $window.FindName($elName)
    if ($null -ne $el) { $ui[$elName] = $el }
}

# ---------------------------------------------------------------- 색
function New-Brush([string]$hex) {
    $b = New-Object System.Windows.Media.SolidColorBrush ([System.Windows.Media.ColorConverter]::ConvertFromString($hex))
    $b.Freeze()
    return $b
}
$paletteLight = @{
    C_1F2633 = '#1F2633'
    C_4453B8 = '#4453B8'
    C_5566D4 = '#5566D4'
    C_677084 = '#677084'
    C_7A8396 = '#7A8396'
    C_7C879B = '#7C879B'
    C_8A93A5 = '#8A93A5'
    C_9AA2B1 = '#9AA2B1'
    C_A3AAB8 = '#A3AAB8'
    C_C3C9F1 = '#C3C9F1'
    C_C9CED8 = '#C9CED8'
    C_D3D8E1 = '#D3D8E1'
    C_DA5442 = '#DA5442'
    C_DDE2EA = '#DDE2EA'
    C_E2E6F8 = '#E2E6F8'
    C_E3E7EE = '#E3E7EE'
    C_E4E8EF = '#E4E8EF'
    C_E6E9FA = '#E6E9FA'
    C_E8EBF2 = '#E8EBF2'
    C_E99A2C = '#E99A2C'
    C_ECEEF2 = '#ECEEF2'
    C_EEF0F4 = '#EEF0F4'
    C_F1F3F8 = '#F1F3F8'
    C_F3D19B = '#F3D19B'
    C_F7F8FB = '#F7F8FB'
    C_FCEFD9 = '#FCEFD9'
    C_FFFFFF = '#FFFFFF'
    C_SWON = '#1F2633'
    C_KNOB = '#FFFFFF'
    C_ERR = '#C2412F'
}
$paletteDark = @{
    C_1F2633 = '#E6E9EF'
    C_4453B8 = '#9AA6F5'
    C_5566D4 = '#8391F2'
    C_677084 = '#9AA3B5'
    C_7A8396 = '#8B94A7'
    C_7C879B = '#8B94A7'
    C_8A93A5 = '#8B94A7'
    C_9AA2B1 = '#7E8799'
    C_A3AAB8 = '#7E8799'
    C_C3C9F1 = '#3F4783'
    C_C9CED8 = '#4A5160'
    C_D3D8E1 = '#3A404C'
    C_DA5442 = '#E86A57'
    C_DDE2EA = '#323845'
    C_E2E6F8 = '#2F3550'
    C_E3E7EE = '#2C323D'
    C_E4E8EF = '#363C48'
    C_E6E9FA = '#2A2F4D'
    C_E8EBF2 = '#2A2F3A'
    C_E99A2C = '#EFA846'
    C_ECEEF2 = '#2C323D'
    C_EEF0F4 = '#2A2F3A'
    C_F1F3F8 = '#2C323D'
    C_F3D19B = '#6B5428'
    C_F7F8FB = '#181C23'
    C_FCEFD9 = '#3A2F1F'
    C_FFFFFF = '#222731'
    C_SWON = '#8391F2'
    C_KNOB = '#F2F4F8'
    C_ERR = '#F07A68'
}
$C = @{}
$script:themeMode = 'system'
$script:themeEff = 'light'
function Get-SystemTheme {
    try {
        $lightApps = (Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name AppsUseLightTheme -ErrorAction Stop).AppsUseLightTheme
        if ([int]$lightApps -eq 0) { return 'dark' }
    } catch {}
    return 'light'
}
function Apply-Theme {
    $script:themeEff = $(if ($script:themeMode -eq 'system') { Get-SystemTheme } else { $script:themeMode })
    $pal = $(if ($script:themeEff -eq 'dark') { $paletteDark } else { $paletteLight })
    # 리소스 사전에는 PowerShell 포장(PSObject)을 벗긴 실제 브러시를 넣어야 함
    foreach ($k in $pal.Keys) { $window.Resources[$k] = [System.Windows.Media.SolidColorBrush](New-Brush $pal[$k]) }
    $C.Ink = $window.Resources['C_1F2633']; $C.Muted = $window.Resources['C_677084']; $C.Hint = $window.Resources['C_7A8396']
    $C.Off = $window.Resources['C_C9CED8']; $C.Lamp = $window.Resources['C_E99A2C']; $C.Moon = $window.Resources['C_5566D4']
    $C.Rose = $window.Resources['C_DA5442']; $C.Error = $window.Resources['C_ERR']; $C.Foot = $window.Resources['C_9AA2B1']
    $C.Bar = $window.Resources['C_7C879B']; $C.Divider = $window.Resources['C_EEF0F4']
    if (-not $script:loading) { Rebuild-AgentRows; Rebuild-TargetRows; Render }
}

function New-Thick([double]$l, [double]$t, [double]$r, [double]$b) {
    return New-Object System.Windows.Thickness($l, $t, $r, $b)
}

# ---------------------------------------------------------------- 언어 적용
function Get-PresetLabel([string]$id) {
    if ($id -eq 'python') { return (T 'preset.python') }
    foreach ($pr in $presets) { if ($pr.id -eq $id) { return $pr.label } }
    return $id
}
function Build-LanguagePickers {
    # 설정 화면의 펼침 목록과 트레이 메뉴의 언어 목록을 함께 만듦
    $ui.LangList.Children.Clear()
    $itemStyle = $window.FindResource('Item')
    $miLang.DropDownItems.Clear()
    foreach ($info in @($script:langs.Values | Sort-Object { $_.order }, { $_.code })) {
        $label = "$($info.name) ($($info.code))"
        $isCurrent = ($info.code -eq $script:lang)
        $row = New-Object System.Windows.Controls.StackPanel
        $row.Orientation = [System.Windows.Controls.Orientation]::Horizontal
        $mark = New-Object System.Windows.Controls.TextBlock
        $mark.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
        $mark.FontSize = 12
        $mark.Width = 24
        $mark.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $mark.Foreground = $C.Moon
        $mark.Text = $(if ($isCurrent) { [string][char]0xE73E } else { '' })
        $txt = New-Object System.Windows.Controls.TextBlock
        $txt.Text = $label
        $txt.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        if ($isCurrent) { $txt.FontWeight = [System.Windows.FontWeights]::SemiBold }
        [void]$row.Children.Add($mark)
        [void]$row.Children.Add($txt)
        $btn = New-Object System.Windows.Controls.Button
        $btn.Style = $itemStyle
        $btn.Tag = [string]$info.code
        $btn.Content = [System.Windows.Controls.StackPanel]$row
        $btn.Add_Click({ param($s, $e)
            $ui.LangPop.IsOpen = $false
            if ([string]$s.Tag -ne $script:lang) { Apply-Language ([string]$s.Tag) }
        })
        [void]$ui.LangList.Children.Add($btn)

        $mi = New-Object System.Windows.Forms.ToolStripMenuItem($label)
        $mi.Tag = [string]$info.code
        $mi.Checked = $isCurrent
        $mi.Add_Click({ param($s, $e) Apply-Language ([string]$s.Tag) })
        [void]$miLang.DropDownItems.Add($mi)
    }
    $cur = $script:langs[$script:lang]
    $ui.LangCurrent.Text = "$($cur.name) ($($cur.code))"
}

function Apply-Language([string]$code) {
    Set-LanguageStrings $code
    foreach ($k in @($script:strings.Keys)) { $window.Resources['s_' + ($k -replace '\.', '_')] = [string]$script:strings[$k] }
    $window.Resources['s_lang_title'] = [string](Get-LangTitle)
    $font = [string]$script:langs[$script:lang].font
    if (-not $font) { $font = 'Segoe UI' }
    $window.Resources['AppFont'] = [System.Windows.Media.FontFamily](New-Object System.Windows.Media.FontFamily($font))
    $window.Resources['DisplayFont'] = [System.Windows.Media.FontFamily](New-Object System.Windows.Media.FontFamily('Segoe UI Variable Display, ' + $font))
    $miOpen.Text = T 'tray.open'
    $miWake60.Text = T 'tray.wake1h'
    $miWakeOff.Text = T 'x.wakeoff'
    $miExit.Text = T 'tray.exit'
    $miLang.Text = Get-LangTitle
    Build-LanguagePickers
    foreach ($t in $script:targets) { if ($t.preset) { $t.label = Get-PresetLabel $t.id } }
    if (-not $script:gpuOk) { $ui.GpuHint.Text = T 'gpu.noHint' }
    if (-not $script:loading) {
        Rebuild-AgentRows
        Rebuild-TargetRows
        Sync-Controls
        Show-View $script:view
        Render
        $script:dirty = $true
    }
}

# ---------------------------------------------------------------- 상태
$legacyPath   = Join-Path $env:APPDATA 'ClaudeTimer.json'
$startupDir   = [Environment]::GetFolderPath('Startup')
$startupLnk   = Join-Path $startupDir 'AI Watchdog.lnk'
$legacyLnk    = Join-Path $startupDir 'Claude 타이머.lnk'
$sessionsPath = Join-Path $env:APPDATA 'AIWatchdog-sessions.csv'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch {}

$script:targets  = New-Object System.Collections.ArrayList
$script:tstate   = @{}
$script:rowRefs  = @{}
$script:activeLabels = @()

$script:idleMin  = 10
$script:cpuTh    = 5.0
$script:graceSec = 120
$script:action   = 2          # 1=화면 끄기, 2=절전, 3=종료
$script:loading  = $true
$script:dirty    = $false
$script:view     = 'main'

$script:tick         = 0
$script:lastCpu      = [datetime]::MinValue
$script:lastLocal    = [datetime]::MinValue
$script:workStart    = Get-Date
$script:running      = $false
$script:holding      = $false
$script:armed        = $false
$script:userBusy     = $false
$script:autoRemain   = -1.0
$script:autoLimit    = 600.0
$script:pending      = 0
$script:pendingTotal = 30
$script:deadline     = Get-Date
$script:remain       = 0
$script:glowOn       = $false
$script:trayState    = ''
$script:reallyExit   = $false
$script:hideTipShown = $false
$script:lastError    = ''
$script:errorAt      = Get-Date
$script:gpuOk        = $true
$script:gpuCat       = $null
$script:gpuPrev      = $null
$script:pickAll      = @()
$script:pickMap      = @{}
$script:gpuTotal     = $null
$script:cpuNow       = $null
$script:awayMin      = 30
$script:awayAction   = 2          # 2=절전, 4=최대 절전, 3=종료
$script:awayRemain   = -1.0
$script:awayLimit    = 1800.0
$script:awayBusy     = ''
$script:forceUntil   = [datetime]::MinValue
$script:forceTotal   = 3600.0
$script:wasWorking   = $false
$script:sessionLabels = New-Object 'System.Collections.Generic.HashSet[string]'
$script:todayKey     = ''
$script:todaySec     = 0.0
$script:hibOk        = $true
$script:popClosedAt  = [datetime]::MinValue
$script:netRate      = 0.0
$script:netTh        = 0.5          # MB/s
$script:prevNetBytes = -1.0
$script:prevNetTime  = Get-Date
$script:lastNet      = [datetime]::MinValue
$script:netBusy      = $false
$script:quietNow     = $false
$script:deadlineMin  = 120          # 02:00
$script:deadlineAction = 3
$script:deadlineFired  = [datetime]::MinValue
$script:deadlineSince  = Get-Date       # 매일 끄기는 이때부터 온 시각만 (나중에 켜거나 깨우면 다음 날부터)
$script:deadlineWaiting = $false
$script:lastMedia    = [datetime]::MinValue
$script:lastCpuBusy  = [datetime]::MinValue
$script:busyPct      = 0.0
$script:lastUse      = Get-Date
$script:quietFrom    = 540          # 09:00
$script:quietTo      = 1080         # 18:00
$script:lockMin      = 5
$script:lockedThisAway = $false
$script:pushProvider = 'telegram'     # telegram | ntfy
$script:cpuCounter   = $null

# ---------------------------------------------------------------- 트레이 아이콘
function New-DotIcon([string]$hex) {
    $bmp = New-Object System.Drawing.Bitmap 32, 32
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([System.Drawing.Color]::Transparent)
    $col = [System.Drawing.ColorTranslator]::FromHtml($hex)
    $pen = New-Object System.Drawing.Pen($col, 4.5)
    $g.DrawEllipse($pen, 4, 4, 24, 24)
    $br = New-Object System.Drawing.SolidBrush($col)
    $g.FillEllipse($br, 11, 11, 10, 10)
    $pen.Dispose(); $br.Dispose(); $g.Dispose()
    return [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
}
$icons = @{
    Off  = New-DotIcon '#9AA2B1'
    Lamp = New-DotIcon '#E99A2C'
    Moon = New-DotIcon '#5566D4'
    Rose = New-DotIcon '#DA5442'
}
try {
    $window.Icon = [System.Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon(
        $icons.Lamp.Handle, [System.Windows.Int32Rect]::Empty,
        [System.Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
} catch {}

$trayIcon = New-Object System.Windows.Forms.NotifyIcon
$trayIcon.Icon = $icons.Off
$trayIcon.Text = 'AI Watchdog'
$trayIcon.Visible = $true
$menu = New-Object System.Windows.Forms.ContextMenuStrip
$miOpen = $menu.Items.Add((T 'tray.open'))
[void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
$miWake60 = $menu.Items.Add((T 'tray.wake1h'))
$miWakeOff = $menu.Items.Add((T 'x.wakeoff'))
[void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
$miLang = New-Object System.Windows.Forms.ToolStripMenuItem((Get-LangTitle))
[void]$menu.Items.Add($miLang)
[void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
$miExit = $menu.Items.Add((T 'tray.exit'))
$trayIcon.ContextMenuStrip = $menu

# ---------------------------------------------------------------- 도우미
function Format-Clock([double]$sec) {
    $s = [int][math]::Floor([math]::Max(0.0, $sec))
    $h = [int][math]::Floor($s / 3600)
    $mm = [int][math]::Floor(($s % 3600) / 60)
    $r = $s % 60
    if ($h -gt 0) { return ('{0}:{1:00}:{2:00}' -f $h, $mm, $r) }
    return ('{0:00}:{1:00}' -f $mm, $r)
}
function Format-Span([int]$sec) {
    if ($sec -lt 60) { return ((T 'unit.sec') -f $sec) }
    $mm = [int][math]::Floor($sec / 60); $r = $sec % 60
    if ($r -eq 0) { return ((T 'unit.min') -f $mm) }
    return ((T 'unit.minsec') -f $mm, $r)
}
function Get-ActWord([int]$a) {
    if (@(1, 2, 3, 4) -contains $a) { return (T "act.word.$a") }
    return ''
}
function Get-ActPhrase([int]$a) {
    if (@(1, 2, 3, 4) -contains $a) { return (T "act.phrase.$a") }
    return ''
}
function Format-Duration([double]$sec) {
    $total = [int][math]::Floor([math]::Max(0.0, $sec))
    if ($total -lt 60) { return ((T 'unit.sec') -f $total) }
    $hh = [int][math]::Floor($total / 3600)
    $mm = [int][math]::Floor(($total % 3600) / 60)
    if ($hh -gt 0) { return ((T 'unit.hourmin') -f $hh, $mm) }
    return ((T 'unit.min') -f $mm)
}
function Test-Hibernate {
    try {
        $hv = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -Name HibernateEnabled -ErrorAction Stop).HibernateEnabled
        return ([int]$hv -ne 0)
    } catch { return $true }
}
function Show-HibernateWarning {
    if ($script:loading -or $script:hibOk) { return }
    $script:lastError = T 'err.hibOff'
    $script:errorAt = Get-Date
}
function Test-ForceAwake { return ((Get-Date) -lt $script:forceUntil) }
function Format-HM([int]$minutes) {
    $v = (($minutes % 1440) + 1440) % 1440
    return ('{0:00}:{1:00}' -f [int][math]::Floor($v / 60), ($v % 60))
}
function Format-Rate([double]$bytesPerSec) {
    if ($bytesPerSec -ge 1MB) { return ('{0:0.#} MB/s' -f ($bytesPerSec / 1MB)) }
    if ($bytesPerSec -ge 1KB) { return ('{0:0} KB/s' -f ($bytesPerSec / 1KB)) }
    return '0 KB/s'
}
function Get-NetIdleSeconds { return ((Get-Date) - $script:lastNet).TotalSeconds }
function Test-NetBusy { return (($ui.SwNet.IsChecked -eq $true) -and ((Get-NetIdleSeconds) -lt $script:graceSec)) }
function Test-QuietTime {
    if ($ui.SwQuiet.IsChecked -ne $true) { return $false }
    $nowMin = (Get-Date).TimeOfDay.TotalMinutes
    $fromM = $script:quietFrom; $toM = $script:quietTo
    if ($fromM -eq $toM) { return $false }
    if ($fromM -lt $toM) { return ($nowMin -ge $fromM -and $nowMin -lt $toM) }
    return ($nowMin -ge $fromM -or $nowMin -lt $toM)
}
function New-Topic {
    $pool = 'abcdefghijkmnpqrstuvwxyz23456789'.ToCharArray()
    $rnd = New-Object System.Random
    return 'aiwatchdog-' + (-join (1..8 | ForEach-Object { $pool[$rnd.Next($pool.Length)] }))
}
function Protect-Secret([string]$plain) {
    if (-not $plain) { return '' }
    try {
        $raw = [System.Text.Encoding]::UTF8.GetBytes($plain)
        $enc = [System.Security.Cryptography.ProtectedData]::Protect($raw, $null, [System.Security.Cryptography.DataProtectionScope]::CurrentUser)
        return 'dpapi:' + [Convert]::ToBase64String($enc)
    } catch { return $plain }
}
function Unprotect-Secret([string]$stored) {
    if (-not $stored) { return '' }
    if (-not $stored.StartsWith('dpapi:')) { return $stored }
    try {
        $enc = [Convert]::FromBase64String($stored.Substring(6))
        $raw = [System.Security.Cryptography.ProtectedData]::Unprotect($enc, $null, [System.Security.Cryptography.DataProtectionScope]::CurrentUser)
        return [System.Text.Encoding]::UTF8.GetString($raw)
    } catch { return '' }
}
$pushLogPath = Join-Path $env:APPDATA 'AIWatchdog-push.log'
$curlExe = Join-Path $env:SystemRoot 'System32\curl.exe'
$script:pushError = ''
$script:curlMode = '4'
function Write-PushLog([string]$line) {
    try { Add-Content -Path $pushLogPath -Value ((Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + '  ' + $line) -Encoding UTF8 } catch {}
}
function Get-TgToken {
    # 공백, 따옴표, 앞에 붙은 "bot" 을 정리
    $tok = ($ui.TxtTgToken.Text -replace '\s', '').Trim('"', "'")
    if ($tok -match '^bot\d+:') { $tok = $tok.Substring(3) }
    return $tok
}
function Get-TgHint([int]$code, [string]$text, [bool]$forFind) {
    $low = $text.ToLower()
    if ($code -eq 401 -or $code -eq 404) { return (T 'tg.err.token') }
    if ($low -match 'chat not found') { return (T 'tg.err.chat') }
    if ($code -eq 403 -or $low -match 'blocked|initiate') { return (T 'tg.err.blocked') }
    if ($code -eq 0) { return (T 'tg.err.network') + "`n" + ((T 'tg.detail') -f $text) }
    $base = $(if ($forFind) { T 'tg.findFailed' } else { T 'push.failedTg' })
    return $base + "`n" + ((T 'tg.detail') -f ("$code $text"))
}
function Format-Arg([string]$value) { return '"' + ($value -replace '"', '\"') + '"' }
function Read-ApiText([string]$body) {
    try { $parsed = $body | ConvertFrom-Json; if ($parsed.description) { return [string]$parsed.description } } catch {}
    return $body
}
function Update-UiNow {
    # 오래 걸리는 요청 전에 "보내는 중..." 같은 글자가 먼저 화면에 보이게 함
    try { $window.Dispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::Background) } catch {}
}
function Invoke-Http([string]$url, [string]$body, [bool]$wait) {
    # 결과: @{ ok; code = HTTP 상태(연결 실패면 0); text = 설명; body = 응답 }
    # Windows 기본 curl.exe 를 우선 사용: IPv6 가 막혀도 IPv4 로 바로 넘어가고, 실패 원인을 정확히 알려 줌
    $bytes = $null
    if ($body) { $bytes = [System.Text.Encoding]::UTF8.GetBytes($body) }
    if (Test-Path $curlExe) {
        # 보낼 내용은 임시 파일로 넘김(오래된 임시 파일은 정리)
        $bodyFile = $null
        if ($null -ne $bytes) {
            $tmpDir = Join-Path $env:TEMP 'AIWatchdog'
            if (-not (Test-Path $tmpDir)) { [void](New-Item -ItemType Directory -Path $tmpDir) }
            Get-ChildItem -Path $tmpDir -Filter '*.json' -ErrorAction SilentlyContinue |
                Where-Object { $_.LastWriteTime -lt (Get-Date).AddMinutes(-10) } | Remove-Item -Force -ErrorAction SilentlyContinue
            $bodyFile = Join-Path $tmpDir ([guid]::NewGuid().ToString() + '.json')
            [System.IO.File]::WriteAllBytes($bodyFile, $bytes)
        }
        # 접속 방식 후보. 지난번에 성공한 방식을 먼저, 실패하면 나머지를 차례로 시도
        #   4 = IPv4 강제, auto = 기본, tls12 = TLS 1.2 고정, norevoke = 인증서 폐기 확인 생략(Windows 보안 모듈에서 멈출 때)
        $allModes = @('4', 'auto', '4-tls12', '4-tls12-norevoke')
        $modes = @($script:curlMode) + @($allModes | Where-Object { $_ -ne $script:curlMode })
        if (-not $wait) { $modes = @($modes[0]) }
        $last = $null
        foreach ($mode in $modes) {
            $argList = @('-sS', '--max-time', '10', '--connect-timeout', '6')
            if ($mode -like '4*') { $argList += '-4' }
            if ($mode -like '*tls12*') { $argList += @('--tls-max', '1.2') }
            if ($mode -like '*norevoke*') { $argList += '--ssl-no-revoke' }
            if ($null -ne $bodyFile) { $argList += @('-H', 'Content-Type: application/json; charset=utf-8', '--data-binary', ('@' + $bodyFile)) }
            if ($wait) { $argList += @('-w', '\n%{http_code}') } else { $argList += @('-o', 'NUL') }
            $argList += $url
            $psi = New-Object System.Diagnostics.ProcessStartInfo
            $psi.FileName = $curlExe
            $psi.Arguments = (($argList | ForEach-Object { Format-Arg $_ }) -join ' ')
            $psi.UseShellExecute = $false
            $psi.CreateNoWindow = $true
            $psi.RedirectStandardOutput = $wait
            $psi.RedirectStandardError = $wait
            if ($wait) { $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8 }
            try {
                $proc = [System.Diagnostics.Process]::Start($psi)
                if (-not $wait) { return @{ ok = $true; code = 0; text = ''; body = '' } }
                $errTask = $proc.StandardError.ReadToEndAsync()
                $out = $proc.StandardOutput.ReadToEnd()
                $proc.WaitForExit()
                $errText = ([string]$errTask.Result).Trim()
                $httpCode = 0
                $respBody = $out
                $nl = $out.LastIndexOf("`n")
                if ($nl -ge 0) {
                    [void][int]::TryParse($out.Substring($nl + 1).Trim(), [ref]$httpCode)
                    $respBody = $out.Substring(0, $nl)
                }
                if ($proc.ExitCode -ne 0) {
                    $last = @{ ok = $false; code = 0; text = ('curl ' + $proc.ExitCode + ' (' + $mode + '): ' + $errText); body = '' }
                    Write-PushLog ('attempt failed: ' + $last.text)
                    continue
                }
                $script:curlMode = $mode     # 서버에 닿은 방식을 기억
                if ($null -ne $bodyFile) { Remove-Item -Path $bodyFile -Force -ErrorAction SilentlyContinue }
                return @{ ok = ($httpCode -ge 200 -and $httpCode -lt 300); code = $httpCode; text = (Read-ApiText $respBody); body = $respBody }
            } catch {
                $last = @{ ok = $false; code = 0; text = [string]$_.Exception.Message; body = '' }
            }
        }
        if ($null -ne $bodyFile) { Remove-Item -Path $bodyFile -Force -ErrorAction SilentlyContinue }
        return $last
    }
    # curl.exe 가 없는 Windows 에서는 .NET 으로
    try {
        if (-not $wait) {
            $wc = New-Object System.Net.WebClient
            $wc.Headers.Add('Content-Type', 'application/json; charset=utf-8')
            $wc.UploadDataAsync((New-Object System.Uri($url)), 'POST', $bytes)
            return @{ ok = $true; code = 0; text = ''; body = '' }
        }
        $req = [System.Net.WebRequest]::Create($url)
        $req.Timeout = 20000
        if ($null -ne $bytes) {
            $req.Method = 'POST'
            $req.ContentType = 'application/json; charset=utf-8'
            $req.ContentLength = $bytes.Length
            $reqStream = $req.GetRequestStream()
            $reqStream.Write($bytes, 0, $bytes.Length)
            $reqStream.Close()
        }
        $resp = $req.GetResponse()
        $reader = New-Object System.IO.StreamReader($resp.GetResponseStream(), [System.Text.Encoding]::UTF8)
        $respBody = $reader.ReadToEnd()
        $reader.Close()
        $httpCode = [int]$resp.StatusCode
        $resp.Close()
        return @{ ok = $true; code = $httpCode; text = ''; body = $respBody }
    } catch {
        $ex = $_.Exception
        while ($null -ne $ex -and -not ($ex -is [System.Net.WebException]) -and $null -ne $ex.InnerException) { $ex = $ex.InnerException }
        $httpCode = 0
        $msg = [string]$ex.Message
        if ($ex -is [System.Net.WebException] -and $null -ne $ex.Response) {
            try { $httpCode = [int]$ex.Response.StatusCode } catch {}
            try {
                $errReader = New-Object System.IO.StreamReader($ex.Response.GetResponseStream(), [System.Text.Encoding]::UTF8)
                $msg = Read-ApiText ($errReader.ReadToEnd())
                $errReader.Close()
            } catch {}
        }
        return @{ ok = $false; code = $httpCode; text = $msg; body = '' }
    }
}
function Find-TelegramChat {
    # 봇이 받은 최근 메시지에서 채팅 ID를 찾아 채움
    $token = Get-TgToken
    if (-not $token) { $ui.PushHint.Text = T 'tg.needToken'; return }
    if ($token -notmatch '^\d+:[A-Za-z0-9_-]{20,}$') { $ui.PushHint.Text = T 'tg.err.token'; return }
    $ui.TxtTgToken.Text = $token
    $ui.PushHint.Text = T 'push.sending'
    Update-UiNow
    $r = Invoke-Http "https://api.telegram.org/bot$token/getUpdates" '' $true
    if (-not $r.ok -and $r.code -eq 409) {
        # 웹훅이 걸려 있으면 getUpdates 가 막힘: 풀고 다시 시도
        [void](Invoke-Http "https://api.telegram.org/bot$token/deleteWebhook" '' $true)
        $r = Invoke-Http "https://api.telegram.org/bot$token/getUpdates" '' $true
    }
    if (-not $r.ok) {
        Write-PushLog ('find chat failed: ' + $r.code + ' ' + $r.text)
        $ui.PushHint.Text = Get-TgHint $r.code $r.text $true
        return
    }
    try { $res = $r.body | ConvertFrom-Json } catch { $ui.PushHint.Text = Get-TgHint 0 $r.body $true; return }
    $chatObj = $null
    foreach ($upd in @($res.result)) {
        foreach ($part in @($upd.message, $upd.edited_message, $upd.channel_post, $upd.my_chat_member)) {
            if ($null -ne $part -and $null -ne $part.chat) { $chatObj = $part.chat }
        }
    }
    if ($null -eq $chatObj) { $ui.PushHint.Text = T 'tg.noMessage'; return }
    $ui.TxtTgChat.Text = [string]$chatObj.id
    $who = @($chatObj.first_name, $chatObj.last_name, $chatObj.title, $chatObj.username) | Where-Object { $_ } | Select-Object -First 1
    if (-not $who) { $who = [string]$chatObj.id }
    $ui.PushHint.Text = (T 'tg.found') -f $who
    Mark-Changed
}
function Send-Push([string]$title, [string]$message, [bool]$wait) {
    # 휴대폰 알림. wait=$true 이면 결과를 기다림(테스트용)
    if (-not $wait -and $ui.SwPush.IsChecked -ne $true) { return $false }
    if ($script:pushProvider -eq 'telegram') {
        $token = Get-TgToken
        $chat = ($ui.TxtTgChat.Text -replace '\s', '')
        if (-not $token -or -not $chat) { return $false }
        $payload = @{ chat_id = $chat; text = ($title + "`n" + $message); disable_web_page_preview = $true } | ConvertTo-Json -Compress
        $url = "https://api.telegram.org/bot$token/sendMessage"
    } else {
        $topic = $ui.TxtTopic.Text.Trim()
        if (-not $topic) { return $false }
        $url = $ui.TxtServer.Text.Trim().TrimEnd('/')
        if (-not $url) { $url = 'https://ntfy.sh' }
        $payload = @{ topic = $topic; title = $title; message = $message } | ConvertTo-Json -Compress
    }
    $r = Invoke-Http $url $payload $wait
    if (-not $r.ok) {
        $script:pushError = $r
        Write-PushLog ('send failed: ' + $r.code + ' ' + $r.text)
    }
    return [bool]$r.ok
}
function Set-ForceAwake([int]$minutes) {
    $ui.PowerPop.IsOpen = $false
    if ($minutes -le 0) {
        $script:forceUntil = [datetime]::MinValue
    } else {
        $script:forceUntil = (Get-Date).AddMinutes($minutes)
        $script:forceTotal = $minutes * 60.0
        if ($script:pending -ne 0) { Cancel-Pending }
    }
    Update-Hold
    Render
}
function Add-Josa([string]$word) {
    # 받침이 있는 한글로 끝나면 '이', 아니면 '가'
    if (-not $word) { return '' }
    $code = [int][char]$word[$word.Length - 1]
    if ($code -ge 0xAC00 -and $code -le 0xD7A3 -and (($code - 0xAC00) % 28) -ne 0) { return $word + '이' }
    return $word + '가'
}
function Get-Subject([string]$name) {
    if ($script:lang -eq 'ko') { return (Add-Josa $name) }
    return $name
}
function Split-Names([string]$text) {
    $out = @()
    foreach ($n in ($text -split ',')) {
        $x = (($n.Trim()) -replace '\.exe$', '').ToLower()
        if ($x) { $out += $x }
    }
    return $out
}
function Get-Enabled { return @($script:targets | Where-Object { $_.enabled }) }
function Find-Target([string]$id) {
    foreach ($t in $script:targets) { if ($t.id -eq $id) { return $t } }
    return $null
}
function Get-TState([string]$id) {
    if (-not $script:tstate.ContainsKey($id)) {
        $script:tstate[$id] = @{
            ownBook = (New-Object AIWatchdog.CpuBook); descBook = (New-Object AIWatchdog.CpuBook); prevTime = (Get-Date); first = $true; logBased = $false; aiCount = 0
            known = (New-Object 'System.Collections.Generic.HashSet[int]')
            lastAct = [datetime]::MinValue; lastLocal = [datetime]::MinValue
            pct = 0.0; gpu = 0.0; mem = 0.0; running = $false
        }
    }
    return $script:tstate[$id]
}
function Get-ModeText([string]$mode) {
    if ($mode -eq 'alive') { return (T 'mode.alive') }
    return (T 'mode.cpu')
}
function Get-IdleSeconds {
    $a = $(if ($script:lastCpu -gt $script:lastLocal) { $script:lastCpu } else { $script:lastLocal })
    return ((Get-Date) - $a).TotalSeconds
}
function Show-Window {
    $window.Show()
    if ($window.WindowState -eq [System.Windows.WindowState]::Minimized) { $window.WindowState = [System.Windows.WindowState]::Normal }
    [void]$window.Activate()
}
function Show-View([string]$v) {
    $script:view = $v
    $vis = [System.Windows.Visibility]::Visible
    $hid = [System.Windows.Visibility]::Collapsed
    $ui.MainView.Visibility     = $(if ($v -eq 'main') { $vis } else { $hid })
    $ui.TargetsView.Visibility  = $(if ($v -eq 'targets') { $vis } else { $hid })
    $ui.SettingsView.Visibility = $(if ($v -eq 'settings') { $vis } else { $hid })
    switch ($v) {
        'targets'  { $ui.TitleText.Text = T 'title.targets' }
        'settings' { $ui.TitleText.Text = T 'x.tip.settings' }
        default    { $ui.TitleText.Text = 'AI Watchdog' }
    }
    if ($v -eq 'main') {
        $ui.BtnSettings.Content = [string][char]0xE713
        $ui.BtnSettings.ToolTip = [string](T 'x.tip.settings')
    } else {
        $ui.BtnSettings.Content = [string][char]0xE72B
        $ui.BtnSettings.ToolTip = [string](T 'tip.back')
    }
    if ($v -ne 'targets') { $ui.PickerPanel.Visibility = $hid }
}

# ---------------------------------------------------------------- 감시 대상 목록 그리기
function Rebuild-AgentRows {
    $ui.AgentList.Children.Clear()
    $script:rowRefs = @{}
    $enabled = @(Get-Enabled)
    if ($enabled.Count -eq 0) {
        $tb = New-Object System.Windows.Controls.TextBlock
        $tb.Text = T 'agent.empty'
        $tb.Foreground = $C.Muted
        $tb.TextWrapping = [System.Windows.TextWrapping]::Wrap
        $tb.Margin = New-Thick 0 6 0 6
        [void]$ui.AgentList.Children.Add($tb)
        return
    }
    foreach ($t in $enabled) {
        $g = New-Object System.Windows.Controls.Grid
        $g.Margin = New-Thick 0 5 0 5
        foreach ($w in @('auto', 'star', 'auto')) {
            $cd = New-Object System.Windows.Controls.ColumnDefinition
            if ($w -eq 'star') { $cd.Width = New-Object System.Windows.GridLength(1, [System.Windows.GridUnitType]::Star) }
            else { $cd.Width = [System.Windows.GridLength]::Auto }
            [void]$g.ColumnDefinitions.Add($cd)
        }
        $dot = New-Object System.Windows.Shapes.Ellipse
        $dot.Width = 8; $dot.Height = 8; $dot.Fill = $C.Off
        $dot.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $dot.Margin = New-Thick 0 0 10 0
        $nameTb = New-Object System.Windows.Controls.TextBlock
        $nameTb.Text = $t.label
        $nameTb.TextTrimming = [System.Windows.TextTrimming]::CharacterEllipsis
        $nameTb.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $statTb = New-Object System.Windows.Controls.TextBlock
        $statTb.Text = T 'agent.checking'
        $statTb.FontSize = 12
        $statTb.Foreground = $C.Muted
        $statTb.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $statTb.Margin = New-Thick 10 0 0 0
        [System.Windows.Controls.Grid]::SetColumn($dot, 0)
        [System.Windows.Controls.Grid]::SetColumn($nameTb, 1)
        [System.Windows.Controls.Grid]::SetColumn($statTb, 2)
        [void]$g.Children.Add($dot); [void]$g.Children.Add($nameTb); [void]$g.Children.Add($statTb)
        [void]$ui.AgentList.Children.Add($g)
        $script:rowRefs[$t.id] = @{ Row = $g; Dot = $dot; Stat = $statTb }
    }
}

function Rebuild-TargetRows {
    $ui.TargetList.Children.Clear()
    $ghostStyle  = $window.FindResource('Ghost')
    $chromeStyle = $window.FindResource('Chrome')
    $swStyle     = $window.FindResource('Switch')
    $i = 0
    foreach ($t in $script:targets) {
        $g = New-Object System.Windows.Controls.Grid
        $g.Margin = New-Thick 0 10 0 10
        foreach ($w in @('star', 'auto', 'auto', 'auto')) {
            $cd = New-Object System.Windows.Controls.ColumnDefinition
            if ($w -eq 'star') { $cd.Width = New-Object System.Windows.GridLength(1, [System.Windows.GridUnitType]::Star) }
            else { $cd.Width = [System.Windows.GridLength]::Auto }
            [void]$g.ColumnDefinitions.Add($cd)
        }

        $info = New-Object System.Windows.Controls.StackPanel
        $info.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $l1 = New-Object System.Windows.Controls.TextBlock
        $l1.Text = $t.label
        $l1.FontWeight = [System.Windows.FontWeights]::SemiBold
        $l1.TextTrimming = [System.Windows.TextTrimming]::CharacterEllipsis
        $l2 = New-Object System.Windows.Controls.TextBlock
        $l2.Text = ((@(Split-Names $t.names) | ForEach-Object { "$_.exe" }) -join ', ')
        $l2.FontSize = 11.5
        $l2.Foreground = $C.Hint
        $l2.TextTrimming = [System.Windows.TextTrimming]::CharacterEllipsis
        [void]$info.Children.Add($l1); [void]$info.Children.Add($l2)
        [System.Windows.Controls.Grid]::SetColumn($info, 0)
        [void]$g.Children.Add($info)

        $mb = New-Object System.Windows.Controls.Button
        $mb.Style = $ghostStyle
        $mb.Padding = New-Thick 8 4 8 4
        $mb.FontSize = 11.5
        $mb.Content = [string](Get-ModeText $t.mode)
        $mb.Tag = $t.id
        $mb.Margin = New-Thick 8 0 0 0
        $mb.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $mb.ToolTip = [string](T 'mode.tip')
        $mb.Add_Click({ param($s, $e) $s.Content = [string](Switch-TargetMode ([string]$s.Tag)) })
        [System.Windows.Controls.Grid]::SetColumn($mb, 1)
        [void]$g.Children.Add($mb)

        if (-not $t.preset) {
            $db = New-Object System.Windows.Controls.Button
            $db.Style = $chromeStyle
            $db.Content = [string][char]0xE74D
            $db.Tag = $t.id
            $db.ToolTip = [string](T 'target.remove')
            $db.Margin = New-Thick 4 0 0 0
            $db.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
            $db.Add_Click({ param($s, $e) Remove-Target ([string]$s.Tag) })
            [System.Windows.Controls.Grid]::SetColumn($db, 2)
            [void]$g.Children.Add($db)
        }

        $sw = New-Object System.Windows.Controls.CheckBox
        $sw.Style = $swStyle
        $sw.IsChecked = [bool]$t.enabled
        $sw.Tag = $t.id
        $sw.Margin = New-Thick 10 0 0 0
        $sw.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        [System.Windows.Automation.AutomationProperties]::SetName($sw, ((T 'target.watchName') -f $t.label))
        $sw.Add_Checked({ param($s, $e) Set-TargetEnabled ([string]$s.Tag) $true })
        $sw.Add_Unchecked({ param($s, $e) Set-TargetEnabled ([string]$s.Tag) $false })
        [System.Windows.Controls.Grid]::SetColumn($sw, 3)
        [void]$g.Children.Add($sw)

        if ($i -gt 0) {
            $line = New-Object System.Windows.Controls.Border
            $line.Height = 1
            $line.Background = $C.Divider
            [void]$ui.TargetList.Children.Add($line)
        }
        [void]$ui.TargetList.Children.Add($g)
        $i++
    }
}

function Set-TargetEnabled([string]$id, [bool]$on) {
    $t = Find-Target $id
    if ($null -eq $t) { return }
    $t.enabled = $on
    (Get-TState $id).first = $true
    Rebuild-AgentRows
    Mark-Changed
}
function Switch-TargetMode([string]$id) {
    $t = Find-Target $id
    if ($null -eq $t) { return '' }
    $t.mode = $(if ($t.mode -eq 'alive') { 'cpu' } else { 'alive' })
    Mark-Changed
    return (Get-ModeText $t.mode)
}
function Remove-Target([string]$id) {
    $t = Find-Target $id
    if ($null -eq $t) { return }
    $script:targets.Remove($t)
    [void]$script:tstate.Remove($id)
    Rebuild-TargetRows
    Rebuild-AgentRows
    if ($ui.PickerPanel.Visibility -eq [System.Windows.Visibility]::Visible) { Load-ProcList }
    Mark-Changed
}

# ---------------------------------------------------------------- 실행 중인 프로그램에서 추가
function Load-ProcList {
    $known = @()
    foreach ($t in $script:targets) { $known += @(Split-Names $t.names) }
    $skip = @('idle', 'system', 'registry', 'smss', 'csrss', 'wininit', 'services', 'lsass', 'svchost', 'fontdrvhost',
              'dwm', 'winlogon', 'memory compression', 'sihost', 'taskhostw', 'explorer', 'ctfmon', 'runtimebroker',
              'searchhost', 'searchindexer', 'startmenuexperiencehost', 'textinputhost', 'shellexperiencehost', 'conhost',
              'dllhost', 'audiodg', 'spoolsv', 'wmiprvse', 'securityhealthservice', 'securityhealthsystray', 'msmpeng',
              'nissrv', 'smartscreen', 'applicationframehost', 'lockapp', 'useroobebroker', 'widgets', 'widgetservice',
              'crashpad_handler', 'werfault', 'lsaiso', 'mpdefendercoreservice', 'secure system')
    $items = New-Object System.Collections.ArrayList
    $script:pickMap = @{}
    foreach ($grp in (Get-Process -ErrorAction SilentlyContinue | Group-Object ProcessName)) {
        $pn = [string]$grp.Name
        $low = $pn.ToLower()
        if ($skip -contains $low -or $known -contains $low) { continue }
        $descText = ''
        try { $descText = [string]$grp.Group[0].Description } catch {}
        if ($descText -and $descText -ne $pn) { $disp = "$descText  ($pn.exe)" } else { $disp = "$pn.exe" }
        if ($script:pickMap.ContainsKey($disp)) { continue }
        $script:pickMap[$disp] = @{ name = $pn; label = $(if ($descText) { $descText } else { $pn }) }
        [void]$items.Add($disp)
    }
    $script:pickAll = @($items | Sort-Object)
    Update-ProcFilter
}
function Update-ProcFilter {
    $q = $ui.TxtSearch.Text.Trim().ToLower()
    $ui.LstProcs.ItemsSource = @($script:pickAll | Where-Object { (-not $q) -or $_.ToLower().Contains($q) })
}
function Add-Picked {
    $sel = $ui.LstProcs.SelectedItem
    if ($null -eq $sel) { $ui.PickHint.Text = T 'pick.first'; return }
    $info = $script:pickMap[[string]$sel]
    if ($null -eq $info) { return }
    $newId = 'c' + [DateTime]::Now.Ticks
    [void]$script:targets.Add(@{ id = $newId; label = $info.label; names = $info.name; mode = 'cpu'; enabled = $true; preset = $false })
    Rebuild-TargetRows
    Rebuild-AgentRows
    Load-ProcList
    $ui.PickHint.Text = (T 'pick.added') -f $info.label
    Mark-Changed
}

# ---------------------------------------------------------------- 설정 저장/불러오기
function Save-Settings {
    try {
        $list = @()
        foreach ($t in $script:targets) {
            $list += @{ id = $t.id; label = $t.label; names = $t.names; mode = $t.mode; enabled = [bool]$t.enabled; preset = [bool]$t.preset }
        }
        @{
            version = 6
            lang = $script:lang; theme = $script:themeMode
            targets = $list
            cpu = $script:cpuTh; grace = $script:graceSec; idle = $script:idleMin; action = $script:action
            auto = ($ui.SwAuto.IsChecked -eq $true); awake = ($ui.SwAwake.IsChecked -eq $true)
            display = ($ui.SwDisplay.IsChecked -eq $true); userIdle = ($ui.SwUser.IsChecked -eq $true)
            gpu = ($ui.SwGpu.IsChecked -eq $true); meters = ($ui.SwMeters.IsChecked -eq $true)
            away = ($ui.SwIdle.IsChecked -eq $true); awayMin = $script:awayMin; awayAction = $script:awayAction
            notify = ($ui.SwNotify.IsChecked -eq $true)
            net = ($ui.SwNet.IsChecked -eq $true); netTh = $script:netTh
            deadline = ($ui.SwDeadline.IsChecked -eq $true); deadlineMin = $script:deadlineMin
            deadlineAction = $script:deadlineAction; deadlineWait = ($ui.SwDeadlineWait.IsChecked -eq $true)
            quiet = ($ui.SwQuiet.IsChecked -eq $true); quietFrom = $script:quietFrom; quietTo = $script:quietTo
            lock = ($ui.SwLock.IsChecked -eq $true); lockMin = $script:lockMin; lockScreen = ($ui.SwLockScreen.IsChecked -eq $true)
            push = ($ui.SwPush.IsChecked -eq $true); pushTopic = $ui.TxtTopic.Text.Trim(); pushServer = $ui.TxtServer.Text.Trim()
            pushProvider = $script:pushProvider; tgToken = (Protect-Secret (Get-TgToken)); tgChat = $ui.TxtTgChat.Text.Trim()
        } | ConvertTo-Json -Depth 5 | Set-Content -Path $settingsPath -Encoding UTF8
        $script:dirty = $false
    } catch {}
}
function Load-Settings {
    $ui.SwAuto.IsChecked = $false
    $ui.SwAwake.IsChecked = $true
    $ui.SwDisplay.IsChecked = $false
    $ui.SwUser.IsChecked = $true
    $ui.SwGpu.IsChecked = $true
    $ui.SwMeters.IsChecked = $true
    $ui.SwIdle.IsChecked = $true
    $ui.SwNotify.IsChecked = $true
    $ui.SwNet.IsChecked = $true
    $ui.SwDeadline.IsChecked = $false
    $ui.SwDeadlineWait.IsChecked = $true
    $ui.SwQuiet.IsChecked = $false
    $ui.SwLock.IsChecked = $false
    $ui.SwLockScreen.IsChecked = $true
    $ui.SwPush.IsChecked = $false
    $ui.TxtTopic.Text = New-Topic
    $ui.TxtServer.Text = 'https://ntfy.sh'

    $cfg = $null
    $legacy = $false
    $ui.RbThemeSystem.IsChecked = $true
    try {
        if (Test-Path $settingsPath) { $cfg = Get-Content $settingsPath -Raw -Encoding UTF8 | ConvertFrom-Json }
        elseif (Test-Path $legacyPath) { $cfg = Get-Content $legacyPath -Raw -Encoding UTF8 | ConvertFrom-Json; $legacy = $true }
    } catch { $cfg = $null }

    if ($null -ne $cfg) {
        try {
            if ($null -ne $cfg.cpu)    { $script:cpuTh    = [math]::Min(50, [math]::Max(0.5, [double]$cfg.cpu)) }
            if ($null -ne $cfg.grace)  { $script:graceSec = [math]::Min(1800, [math]::Max(30, [int]$cfg.grace)) }
            if ($null -ne $cfg.idle)   { $script:idleMin  = [math]::Min(240, [math]::Max(1, [int]$cfg.idle)) }
            if ($null -ne $cfg.action) { $script:action   = [math]::Min(4, [math]::Max(1, [int]$cfg.action)) }
            if ($null -ne $cfg.awayMin) { $script:awayMin = [math]::Min(240, [math]::Max(5, [int]$cfg.awayMin)) }
            if ($null -ne $cfg.awayAction -and @(2, 3, 4) -contains [int]$cfg.awayAction) { $script:awayAction = [int]$cfg.awayAction }
            if ($null -ne $cfg.away)     { $ui.SwIdle.IsChecked    = [bool]$cfg.away }
            if ($null -ne $cfg.notify)   { $ui.SwNotify.IsChecked  = [bool]$cfg.notify }
            if (@('light', 'dark', 'system') -contains [string]$cfg.theme) { $script:themeMode = [string]$cfg.theme }
            if ($null -ne $cfg.net)      { $ui.SwNet.IsChecked     = [bool]$cfg.net }
            if ($null -ne $cfg.netTh)    { $script:netTh = [math]::Min(50, [math]::Max(0.5, [double]$cfg.netTh)) }
            if ([int]$cfg.version -lt 6 -and $script:netTh -eq 1) { $script:netTh = 0.5 }   # 예전 기본값 1 MB/s 는 느린 다운로드를 놓침
            if ($null -ne $cfg.deadline) { $ui.SwDeadline.IsChecked = [bool]$cfg.deadline }
            if ($null -ne $cfg.deadlineMin) { $script:deadlineMin = ((([int]$cfg.deadlineMin) % 1440) + 1440) % 1440 }
            if ($null -ne $cfg.deadlineAction -and @(2, 3, 4) -contains [int]$cfg.deadlineAction) { $script:deadlineAction = [int]$cfg.deadlineAction }
            if ($null -ne $cfg.deadlineWait) { $ui.SwDeadlineWait.IsChecked = [bool]$cfg.deadlineWait }
            if ($null -ne $cfg.quiet)    { $ui.SwQuiet.IsChecked = [bool]$cfg.quiet }
            if ($null -ne $cfg.quietFrom) { $script:quietFrom = ((([int]$cfg.quietFrom) % 1440) + 1440) % 1440 }
            if ($null -ne $cfg.quietTo)   { $script:quietTo = ((([int]$cfg.quietTo) % 1440) + 1440) % 1440 }
            if ($null -ne $cfg.lock)     { $ui.SwLock.IsChecked = [bool]$cfg.lock }
            if ($null -ne $cfg.lockMin)  { $script:lockMin = [math]::Min(60, [math]::Max(1, [int]$cfg.lockMin)) }
            if ($null -ne $cfg.lockScreen) { $ui.SwLockScreen.IsChecked = [bool]$cfg.lockScreen }
            if ($null -ne $cfg.push)     { $ui.SwPush.IsChecked = [bool]$cfg.push }
            if ($cfg.pushTopic)          { $ui.TxtTopic.Text = [string]$cfg.pushTopic }
            if ($cfg.pushServer)         { $ui.TxtServer.Text = [string]$cfg.pushServer }
            if (@('telegram', 'ntfy') -contains [string]$cfg.pushProvider) { $script:pushProvider = [string]$cfg.pushProvider }
            if ($cfg.tgToken)            { $ui.TxtTgToken.Text = Unprotect-Secret ([string]$cfg.tgToken) }
            if ($cfg.tgChat)             { $ui.TxtTgChat.Text = [string]$cfg.tgChat }
            if ($null -ne $cfg.auto)     { $ui.SwAuto.IsChecked    = [bool]$cfg.auto }
            if ($null -ne $cfg.awake)    { $ui.SwAwake.IsChecked   = [bool]$cfg.awake }
            if ($null -ne $cfg.display)  { $ui.SwDisplay.IsChecked = [bool]$cfg.display }
            # userIdle 은 더 이상 끌 수 없음 (사용 중이면 항상 미룸)
            if ($null -ne $cfg.gpu)      { $ui.SwGpu.IsChecked     = [bool]$cfg.gpu }
            if ($null -ne $cfg.meters)   { $ui.SwMeters.IsChecked  = [bool]$cfg.meters }
        } catch {}
    }

    # 저장된 감시 대상
    $saved = @{}
    $customs = @()
    if ($null -ne $cfg -and -not $legacy -and $null -ne $cfg.targets) {
        foreach ($o in @($cfg.targets)) {
            $t = @{
                id = [string]$o.id; label = [string]$o.label; names = [string]$o.names
                mode = $(if ([string]$o.mode -eq 'alive') { 'alive' } else { 'cpu' })
                enabled = [bool]$o.enabled; preset = [bool]$o.preset
            }
            if (-not $t.id -or -not $t.names) { continue }
            if ($t.preset) { $saved[$t.id] = $t } else { $customs += $t }
        }
    }
    $fresh = ($null -eq $cfg) -or $legacy
    $script:targets.Clear()
    foreach ($pr in $presets) {
        if ($saved.ContainsKey($pr.id)) {
            $t = $saved[$pr.id]
            $t.label = Get-PresetLabel $pr.id; $t.names = $pr.names; $t.logs = $pr.logs     # 기본 대상의 이름·기록 종류는 항상 최신으로
            [void]$script:targets.Add($t)
        } else {
            [void]$script:targets.Add(@{ id = $pr.id; label = (Get-PresetLabel $pr.id); names = $pr.names; mode = $pr.mode; logs = $pr.logs
                                         enabled = ($fresh -and $pr.id -eq 'claude'); preset = $true })
        }
    }
    foreach ($t in $customs) { [void]$script:targets.Add($t) }

    # 예전 Claude 타이머에서 쓰던 이름 옮겨 오기
    if ($legacy -and $cfg.names) {
        foreach ($n in @(Split-Names ([string]$cfg.names))) {
            if ($n -eq 'claude') { continue }
            [void]$script:targets.Add(@{ id = 'c' + $n; label = $n; names = $n; mode = 'cpu'; enabled = $true; preset = $false })
        }
    }

    switch ($script:action) { 1 { $ui.RbScreen.IsChecked = $true } 3 { $ui.RbShut.IsChecked = $true } 4 { $ui.RbHib.IsChecked = $true } default { $ui.RbSleep.IsChecked = $true } }
    switch ($script:awayAction) { 3 { $ui.RbAwayShut.IsChecked = $true } 4 { $ui.RbAwayHib.IsChecked = $true } default { $ui.RbAwaySleep.IsChecked = $true } }
    if ($script:pushProvider -eq 'telegram') { $ui.RbPushTg.IsChecked = $true } else { $ui.RbPushNtfy.IsChecked = $true }
    switch ($script:themeMode) { 'light' { $ui.RbThemeLight.IsChecked = $true } 'dark' { $ui.RbThemeDark.IsChecked = $true } default { $ui.RbThemeSystem.IsChecked = $true } }
    switch ($script:deadlineAction) { 2 { $ui.RbDlSleep.IsChecked = $true } 4 { $ui.RbDlHib.IsChecked = $true } default { $ui.RbDlShut.IsChecked = $true } }

    # 예전 시작 프로그램 바로가기를 새 이름으로 교체
    if (Test-Path $legacyLnk) {
        try { Remove-Item $legacyLnk -Force; Set-Startup $true } catch {}
    }
    $ui.SwStartup.IsChecked = (Test-Path $startupLnk)
    if ($legacy) { $script:dirty = $true }
}
function Set-PanelOn($panel, [bool]$on) {
    $panel.IsEnabled = $on
    $panel.Opacity = $(if ($on) { 1.0 } else { 0.45 })
}
function Sync-Controls {
    $ui.IdleVal.Text  = (T 'unit.min') -f $script:idleMin
    $ui.CpuVal.Text   = ('{0:0.#}%' -f $script:cpuTh)
    $ui.GraceVal.Text = Format-Span $script:graceSec
    $ui.AwayVal.Text  = (T 'unit.min') -f $script:awayMin
    $ui.NetThVal.Text = ('{0:0.#} MB/s' -f $script:netTh)
    $ui.DeadlineVal.Text  = Format-HM $script:deadlineMin
    $ui.QuietFromVal.Text = Format-HM $script:quietFrom
    $ui.QuietToVal.Text   = Format-HM $script:quietTo
    $ui.LockVal.Text  = (T 'unit.min') -f $script:lockMin
    $ui.IdleSleepHint.Text = (T 'away.hint') -f $script:awayMin, (Get-ActPhrase $script:awayAction)
    Set-PanelOn $ui.AutoPanel ($ui.SwAuto.IsChecked -eq $true)
    Set-PanelOn $ui.NetRow ($ui.SwNet.IsChecked -eq $true)
    Set-PanelOn $ui.DeadlinePanel ($ui.SwDeadline.IsChecked -eq $true)
    Set-PanelOn $ui.QuietPanel ($ui.SwQuiet.IsChecked -eq $true)
    Set-PanelOn $ui.LockPanel ($ui.SwLock.IsChecked -eq $true)
    Set-PanelOn $ui.PushPanel ($ui.SwPush.IsChecked -eq $true)
    $ui.SwDisplay.IsEnabled = ($ui.SwAwake.IsChecked -eq $true)
    $ui.SwUser.IsChecked = $true; $ui.SwUser.IsEnabled = $false
    # 규칙 칩 (설정 스위치가 기준)
    $ui.ChAwake.IsChecked    = ($ui.SwAwake.IsChecked -eq $true)
    $ui.ChNet.IsChecked      = ($ui.SwNet.IsChecked -eq $true)
    $ui.ChAway.IsChecked     = ($ui.SwIdle.IsChecked -eq $true)
    $ui.ChDeadline.IsChecked = ($ui.SwDeadline.IsChecked -eq $true)
    $ui.ChLock.IsChecked     = ($ui.SwLock.IsChecked -eq $true)
    $ui.ChPush.IsChecked     = ($ui.SwPush.IsChecked -eq $true)
    $offText = T 'hero.off'
    $ui.ChAwakeVal.Text    = $(if ($ui.ChAwake.IsChecked) { T 'chip.on.awake' } else { $offText })
    $ui.ChNetVal.Text      = $(if ($ui.ChNet.IsChecked) { ('{0:0.#} MB/s' -f $script:netTh) } else { $offText })
    $ui.ChAwayVal.Text     = $(if ($ui.ChAway.IsChecked) { (T 'chip.after') -f $script:awayMin } else { $offText })
    $ui.ChDeadlineVal.Text = $(if ($ui.ChDeadline.IsChecked) { Format-HM $script:deadlineMin } else { $offText })
    $ui.ChLockVal.Text     = $(if ($ui.ChLock.IsChecked) { (T 'chip.after') -f $script:lockMin } else { $offText })
    $ui.ChPushVal.Text     = $(if ($ui.ChPush.IsChecked) { $(if ($script:pushProvider -eq 'telegram') { 'Telegram' } else { 'ntfy' }) } else { $offText })
    $ui.TgPanel.Visibility   = $(if ($script:pushProvider -eq 'telegram') { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed })
    $ui.NtfyPanel.Visibility = $(if ($script:pushProvider -eq 'telegram') { [System.Windows.Visibility]::Collapsed } else { [System.Windows.Visibility]::Visible })
    # "AI가 끝나면" 흐름의 끝 아이콘
    $flowKey = switch ($script:action) { 1 { 'screen' } 3 { 'power' } 4 { 'hib' } default { 'moon' } }
    $ui.FlowIcon.Data = [System.Windows.Media.Geometry]::Parse($iconData[$flowKey])
    $ui.FlowText.Text = Get-ActWord $script:action
    $ui.MeterPanel.Visibility = $(if ($ui.SwMeters.IsChecked -eq $true) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed })
}
function Mark-Changed {
    if ($script:loading) { return }
    $script:dirty = $true
    Sync-Controls
}
function Set-Startup([bool]$on) {
    try {
        if ($on) {
            $sh = New-Object -ComObject WScript.Shell
            $lnk = $sh.CreateShortcut($startupLnk)
            $lnk.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
            $lnk.Arguments = "-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Tray"
            $lnk.WorkingDirectory = $PSScriptRoot
            $lnk.Description = 'AI Watchdog'
            $lnk.Save()
        } elseif (Test-Path $startupLnk) {
            Remove-Item $startupLnk -Force
        }
    } catch {
        $script:lastError = (T 'err.startup') -f $_.Exception.Message
        $script:errorAt = Get-Date
    }
}

# ---------------------------------------------------------------- PC 사용량
function Initialize-Meters {
    try {
        $script:cpuCounter = New-Object System.Diagnostics.PerformanceCounter('Processor Information', '% Processor Utility', '_Total')
        [void]$script:cpuCounter.NextValue()
    } catch {
        try {
            $script:cpuCounter = New-Object System.Diagnostics.PerformanceCounter('Processor', '% Processor Time', '_Total')
            [void]$script:cpuCounter.NextValue()
        } catch { $script:cpuCounter = $null }
    }
    try {
        $adapters = @(Get-CimInstance Win32_VideoController -ErrorAction Stop | ForEach-Object { [string]$_.Name })
        $gpuName = @($adapters | Where-Object { $_ -match 'NVIDIA|GeForce|RTX|Quadro|AMD|Radeon|Arc' })[0]
        if (-not $gpuName) { $gpuName = $adapters[0] }
        if ($gpuName) {
            $ui.GpuBox.ToolTip = $gpuName
        }
    } catch {}
}
function Set-Meter($loadText, $bar, $value) {
    if ($null -eq $value) {
        $loadText.Text = '-'
        $bar.RenderTransform.ScaleX = 0
        return
    }
    $v = [math]::Max(0.0, [math]::Min(100, [double]$value))
    $loadText.Text = ('{0:0}%' -f $v)
    $bar.RenderTransform.ScaleX = $v / 100
    $bar.Background = $(if ($v -ge 90) { $C.Rose } else { $C.Bar })
}
function Update-Meters {
    $script:cpuNow = $null
    if ($null -ne $script:cpuCounter) {
        try { $script:cpuNow = [math]::Min(100, [double]$script:cpuCounter.NextValue()) } catch { $script:cpuCounter = $null }
    }
    if ($ui.SwMeters.IsChecked -ne $true -or -not $window.IsVisible) { return }   # 창이 숨어 있으면 그리지 않음
    Set-Meter $ui.CpuLoad $ui.CpuBar $script:cpuNow

    $memInfo = [AIWatchdog.Native]::Memory()
    if ($memInfo[0] -gt 0) {
        Set-Meter $ui.RamLoad $ui.RamBar (100.0 * $memInfo[1] / $memInfo[0])
        $ui.RamBox.ToolTip = (T 'tip.ram') -f ($memInfo[1] / 1GB), ($memInfo[0] / 1GB)
    } else {
        Set-Meter $ui.RamLoad $ui.RamBar $null
    }

    $netNow = (Get-NetIdleSeconds) -lt 15
    $ui.NetLoad.Text = Format-Rate $script:netRate
    $ui.NetBar.RenderTransform.ScaleX = [math]::Min(1, $script:netRate / 12.5MB)
    $ui.NetBar.Background = $(if ($netNow -and $ui.SwNet.IsChecked -eq $true) { $C.Lamp } else { $C.Bar })
    $ui.NetBox.ToolTip = [string]$(if ($netNow) { T 'hero.download' } else { T 'tip.netQuiet' })
    $ui.CpuBox.ToolTip = (T 'tip.cpu') -f [Environment]::ProcessorCount

    if ($script:gpuOk) {
        Set-Meter $ui.GpuLoad $ui.GpuBar $script:gpuTotal
    } else {
        Set-Meter $ui.GpuLoad $ui.GpuBar $null
        $ui.GpuBox.ToolTip = [string](T 'tip.noGpu')
    }
}

function Read-NetBytes {
    $sum = 0.0
    foreach ($nic in [System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()) {
        try {
            if ($nic.OperationalStatus -ne [System.Net.NetworkInformation.OperationalStatus]::Up) { continue }
            $nicType = [string]$nic.NetworkInterfaceType
            if ($nicType -eq 'Loopback' -or $nicType -eq 'Tunnel') { continue }
            $ipStat = $nic.GetIPv4Statistics()
            $sum += [double]$ipStat.BytesReceived + [double]$ipStat.BytesSent
        } catch {}
    }
    return $sum
}
function Update-Net {
    $now = Get-Date
    $total = Read-NetBytes
    if ($script:prevNetBytes -ge 0) {
        $dt = ($now - $script:prevNetTime).TotalSeconds
        if ($dt -gt 0) { $script:netRate = [math]::Max(0.0, $total - $script:prevNetBytes) / $dt }
    }
    $script:prevNetBytes = $total
    $script:prevNetTime = $now
    if ($script:netRate -ge ($script:netTh * 1MB)) { $script:lastNet = $now }
}

# ---------------------------------------------------------------- 감지
function Reset-Baseline {
    foreach ($k in @($script:tstate.Keys)) { $script:tstate[$k].first = $true }
}

function Read-GpuByPid {
    # 프로세스별 GPU 사용률(%) - 두 번째 측정부터 값이 나옴
    $res = @{}
    if (-not $script:gpuOk) { return $res }
    try {
        if ($null -eq $script:gpuCat) { $script:gpuCat = New-Object System.Diagnostics.PerformanceCounterCategory('GPU Engine') }
        $data = $script:gpuCat.ReadCategory()
        $coll = $data['Utilization Percentage']
        $cur = @{}
        $engines = @{}
        if ($null -ne $coll) {
            foreach ($key in @($coll.Keys)) {
                $sample = $coll[$key].Sample
                $cur[$key] = $sample
                if ($null -ne $script:gpuPrev -and $script:gpuPrev.ContainsKey($key)) {
                    $v = [System.Diagnostics.CounterSample]::Calculate($script:gpuPrev[$key], $sample)
                    $engKey = ([string]$key) -replace '^pid_\d+_', ''
                    if ($engines.ContainsKey($engKey)) { $engines[$engKey] += [double]$v } else { $engines[$engKey] = [double]$v }
                    if ([string]$key -match '^pid_(\d+)_') {
                        $procId = [int]$Matches[1]
                        if ($res.ContainsKey($procId)) { $res[$procId] += [double]$v } else { $res[$procId] = [double]$v }
                    }
                }
            }
        }
        $script:gpuPrev = $cur
        if ($engines.Count -gt 0) {
            $script:gpuTotal = [math]::Min(100, (@($engines.Values) | Measure-Object -Maximum).Maximum)
        } elseif ($null -eq $script:gpuTotal -and $null -ne $coll) {
            $script:gpuTotal = 0.0
        }
    } catch {
        $script:gpuOk = $false
        $ui.GpuHint.Text = T 'gpu.noHint'
    }
    return $res
}

# ---------------------------------------------------------------- AI 대화 기록으로 판정 (맥판 logic.js 의 logWorking 과 같음)
# "AI 가 일하는 중" = 프로그램이 켜진 게 아니라 그 안에서 AI 가 실제로 일하는 것.
$LOG_FRESH = 10; $LOG_REQUEST = 15 * 60; $LOG_TOOL = 30 * 60; $LOG_OTHER = 120
function Test-LogEnded($e) {
    return (($e.Type -eq 'system' -and ($e.Sub -eq 'stop_hook_summary' -or $e.Sub -eq 'turn_duration')) -or
        ($e.Type -eq 'assistant' -and $e.Stop -eq 'end_turn' -and -not $e.Tool) -or
        $e.Sub -eq 'task_complete' -or $e.Sub -eq 'turn_aborted')
}
function Get-LogWorking($entries, [double]$nowUnix) {
    $count = 0
    foreach ($e in @($entries)) {
        if ($null -eq $e -or (Test-LogEnded $e)) { continue }
        $age = $nowUnix - $e.T
        $limit = $(if ($e.Type -eq 'api-request') { $LOG_REQUEST } elseif ($e.Tool) { $LOG_TOOL } else { $LOG_OTHER })
        if ($age -le $LOG_FRESH -or $age -le $limit) { $count++ }
    }
    return $count
}

function Update-Signals {
    $now = Get-Date
    $nowUnix = ([DateTimeOffset]$now).ToUnixTimeMilliseconds() / 1000.0
    $enabled = @(Get-Enabled)

    # 프로세스 목록은 스냅숏 한 번 (이름·부모만). CPU·메모리는 감시 대상 트리에만 읽음
    [AIWatchdog.Procs]::Take()
    $infos = @{}
    $anyRunning = $false
    foreach ($t in $enabled) {
        # Claude Code 는 명령을 bash·PowerShell 로 실행하고, cmd 는 MCP 서버(cmd /c npx …)를 띄울 때 씀 → 명령으로 세지 않음
        $shells = $(if ($t.logs -eq 'claude') { @($shellNames | Where-Object { $_ -ne 'cmd' }) } else { $shellNames })
        $info = [AIWatchdog.Procs]::Target([string[]]@(Split-Names $t.names), [string[]]$helperNames, [string[]]$shells)
        $infos[$t.id] = $info
        if ($info.Running) { $anyRunning = $true }
    }
    $gpuMap = @{}
    $useGpu = ($ui.SwGpu.IsChecked -eq $true)
    if ((($ui.SwMeters.IsChecked -eq $true) -and $window.IsVisible) -or ($anyRunning -and $useGpu)) {
        $gpuRaw = Read-GpuByPid
        if ($useGpu) { $gpuMap = $gpuRaw }
    }

    foreach ($t in $enabled) {
        $st = Get-TState $t.id
        $info = $infos[$t.id]
        $st.running = $info.Running
        $first = $st.first
        $memBytes = $info.Mem

        $descIds = New-Object 'System.Collections.Generic.HashSet[int]'
        foreach ($dId in $info.DescIds) { [void]$descIds.Add([int]$dId) }

        $gpu = 0.0
        if ($gpuMap.Count -gt 0 -and $st.running) {
            foreach ($k in @($gpuMap.Keys)) { if ($descIds.Contains([int]$k) -or $info.OwnIds -contains [int]$k) { $gpu += $gpuMap[$k] } }
        }

        $newFound = $false
        if (-not $first) {
            foreach ($dId in $descIds) { if (-not $st.known.Contains($dId)) { $newFound = $true; break } }
        }
        $st.known = $descIds

        $dt = ($now - $st.prevTime).TotalSeconds
        if ($dt -le 0) { $dt = 1 }
        $st.logBased = ($t.logs -and $t.mode -ne 'alive' -and [AIWatchdog.AiLogs]::Has($t.logs))
        $pct = $st.ownBook.Step($info.OwnIds, $info.OwnCpus, $dt, $first)
        # 대화 기록이 있는 앱은 셸에서 실행한 명령만 셈
        if ($st.logBased) { $lpct = $st.descBook.Step($info.ShellIds, $info.ShellCpus, $dt, $first) }
        else { $lpct = $st.descBook.Step($info.DescIds, $info.DescCpus, $dt, $first) }
        if ($first) { $gpu = 0 }
        $st.prevTime = $now
        $st.first = (-not $st.running)      # 꺼져 있으면 다음에 켜질 때 기준을 새로 잡음
        $st.pct = $pct; $st.gpu = $gpu; $st.mem = $memBytes

        # 대화 기록이 있는 앱(Claude·Codex)은 기록으로만 "AI 작업"을 봄 — 창을 그리는 CPU, 대화를 열 때 켜지는
        # MCP 서버 같은 하위 프로세스는 세지 않음. 셸에서 실행한 명령이 CPU 를 쓰면(빌드 등) "명령 실행 중".
        $st.aiCount = 0
        if ($st.running -and $st.logBased) {
            $st.aiCount = Get-LogWorking ([AIWatchdog.AiLogs]::Snapshot($t.logs)) $nowUnix
            if ($st.aiCount -gt 0) { $st.lastAct = $now }
            if (-not $first -and $lpct -ge 1.0) { $st.lastLocal = $now }
        } elseif ($st.running -and -not $first) {
            if ($t.mode -eq 'alive') { $st.lastAct = $now }
            if ($pct -ge $script:cpuTh) { $st.lastAct = $now }
            if ($gpu -ge 5) { $st.lastAct = $now }
            if ($newFound -or $lpct -ge 1.0) { $st.lastLocal = $now }
        }
    }

    # 전체 상태
    $idleBefore = Get-IdleSeconds
    $la = [datetime]::MinValue; $ll = [datetime]::MinValue
    foreach ($t in $enabled) {
        $st = Get-TState $t.id
        if ($st.lastAct -gt $la) { $la = $st.lastAct }
        if ($st.lastLocal -gt $ll) { $ll = $st.lastLocal }
    }
    $script:running = $anyRunning
    $script:lastCpu = $la
    $script:lastLocal = $ll
    if ((Get-IdleSeconds) -lt 2 -and $idleBefore -ge $script:graceSec) { $script:workStart = $now }

    Update-AgentRows $enabled $now
}

function Update-AgentRows($enabled, [datetime]$now) {
    $active = @()
    foreach ($t in $enabled) {
        if (-not $script:rowRefs.ContainsKey($t.id)) { continue }
        $r = $script:rowRefs[$t.id]
        $st = Get-TState $t.id
        $lit = $true
        if (-not $st.running) {
            $r.Dot.Fill = $C.Off; $r.Stat.Text = T 'hero.off'; $lit = $false
        } elseif ($st.logBased -and $st.aiCount -gt 0) {
            $r.Stat.Text = $(if ($st.aiCount -gt 1) { (T 'agent.aiN') -f $st.aiCount } else { T 'agent.ai' })
        } elseif (($now - $st.lastLocal).TotalSeconds -lt 30) {
            $r.Stat.Text = T 'agent.cmd'
        } elseif ($st.logBased) {
            $r.Dot.Fill = $C.Moon; $r.Stat.Text = T 'hero.idle'; $lit = $false
        } elseif ($t.mode -eq 'alive') {
            $r.Stat.Text = T 'agent.running'
        } elseif ($st.gpu -ge 5) {
            $r.Stat.Text = ('GPU {0:0}%' -f $st.gpu)
        } elseif (($now - $st.lastAct).TotalSeconds -lt 15) {
            $r.Stat.Text = (T 'agent.working') -f $st.pct
        } else {
            $r.Dot.Fill = $C.Moon; $r.Stat.Text = T 'hero.idle'; $lit = $false
        }
        if ($lit) { $r.Dot.Fill = $C.Lamp; $active += $t.label }
        $r.Stat.Foreground = $(if ($lit) { $C.Ink } else { $C.Muted })
        if ($st.running) { $r.Row.ToolTip = (T 'agent.mem') -f ($st.mem / 1GB) } else { $r.Row.ToolTip = $null }
    }
    $script:activeLabels = $active
}

function Test-AiWorking { return ($script:running -and (Get-IdleSeconds) -lt $script:graceSec) }
function Get-UseIdle {
    # 사람이 PC 를 안 쓴 시간(초). 영상 재생·화상회의처럼 다른 앱이 화면을 켜 두라고 한 동안은 쓰는 중으로 봄
    $u = [AIWatchdog.Native]::IdleMillis() / 1000.0
    return [math]::Min($u, ((Get-Date) - $script:lastMedia).TotalSeconds)
}
function Update-Use {
    $now = Get-Date
    # 측정이 2분 넘게 끊겼으면 PC 가 잠들었던 것
    if (($now - $script:lastUse).TotalSeconds -gt 120) { $script:deadlineSince = $now }
    $script:lastUse = $now
    if ($null -ne $script:cpuNow -and $script:cpuNow -ge 25) { $script:lastCpuBusy = $now; $script:busyPct = $script:cpuNow }
    # 우리가 화면을 켜 두는 중이면 다른 앱의 요청인지 알 수 없어서 보지 않음
    $ours = $script:holding -and $ui.SwDisplay.IsChecked -eq $true
    if (-not $ours -and [AIWatchdog.Native]::IdleMillis() -gt 20000 -and [AIWatchdog.Native]::DisplayRequired()) { $script:lastMedia = $now }
}

function Update-Hold {
    $aiHold = ($ui.SwAwake.IsChecked -eq $true) -and $script:running -and ((Get-IdleSeconds) -lt $script:graceSec)
    $want = (Test-ForceAwake) -or $aiHold -or (Test-NetBusy)
    if ($want) {
        $flag = $(if ($ui.SwDisplay.IsChecked -eq $true) { $ES_HOLD_DISPLAY } else { $ES_HOLD })
        [void][AIWatchdog.Native]::SetThreadExecutionState($flag)
        $script:holding = $true
    } elseif ($script:holding) {
        [void][AIWatchdog.Native]::SetThreadExecutionState($ES_RELEASE)
        $script:holding = $false
    }
}

function Update-Auto {
    $script:autoRemain = -1.0
    $script:userBusy = $false
    $script:netBusy = $false
    $script:quietNow = $false
    $aiIdle = Get-IdleSeconds
    if ($script:running -and $aiIdle -lt 10) { $script:armed = $true }
    if ($ui.SwAuto.IsChecked -ne $true -or -not $script:armed -or $script:pending -ne 0) { return }
    if (Test-ForceAwake) { return }
    if ($aiIdle -lt $script:graceSec) { return }   # 아직 일하는 중으로 봄
    if (Test-QuietTime) { $script:quietNow = $true; return }

    $eff = $aiIdle - $script:graceSec
    # 키보드·마우스를 쓰는 중이면 항상 미룸 (끌 수 없음): AI 가 쉰 시간과 사람이 손을 뗀 시간 중 짧은 쪽으로 셈
    $u = Get-UseIdle
    if ($u -lt $eff) { $eff = $u; $script:userBusy = ($u -lt 30) }
    if ($ui.SwNet.IsChecked -eq $true) {
        $netEff = (Get-NetIdleSeconds) - $script:graceSec
        if ($netEff -lt $eff) { $eff = [math]::Max(0.0, $netEff); $script:netBusy = ($netEff -lt 0) }
    }
    $script:autoLimit = $script:idleMin * 60.0
    $script:autoRemain = [math]::Max(0.0, $script:autoLimit - $eff)
    if ($eff -ge $script:autoLimit) {
        $script:armed = $false
        $script:autoRemain = -1.0
        if ($script:action -eq 1) { Invoke-Action 1 } else { Start-Pending $script:action 30 'auto' }
    }
}

function Update-Away {
    # AI가 쉬고, 사람도 PC를 안 쓰면 잠들기 ("작업이 끝나면 자동으로"와 별개)
    $script:awayRemain = -1.0
    $script:awayBusy = ''
    if ($ui.SwIdle.IsChecked -ne $true -or $script:pending -ne 0 -or (Test-ForceAwake)) { return }
    if ($script:running -and (Get-IdleSeconds) -lt $script:graceSec) { return }   # AI가 일하는 중
    if ($script:autoRemain -ge 0) { return }                                      # 작업 종료 자동 실행이 세는 중
    if (Test-QuietTime) { $script:quietNow = $true; return }
    $script:awayLimit = $script:awayMin * 60.0
    $now = Get-Date
    # 렌더링 중 잠깐 내려가는 것은 끝난 게 아님 → 3분 동안 계속 한가해야 함
    if (($now - $script:lastCpuBusy).TotalSeconds -lt 180) { $script:awayBusy = 'cpu'; return }
    if (Test-NetBusy) { $script:awayBusy = 'net'; return }
    # 사람이 손을 뗀 때와 AI·다운로드·잠시 깨워 두기가 끝난 때 중 가장 늦은 때부터 셈
    $userIdle = [math]::Min((Get-UseIdle), (Get-IdleSeconds))
    $userIdle = [math]::Min($userIdle, ($now - $script:forceUntil).TotalSeconds)
    if ($ui.SwNet.IsChecked -eq $true) { $userIdle = [math]::Min($userIdle, (Get-NetIdleSeconds)) }
    $script:awayRemain = [math]::Max(0.0, $script:awayLimit - $userIdle)
    if ($userIdle -ge $script:awayLimit) {
        $script:awayRemain = -1.0
        Start-Pending $script:awayAction 30 'away'
    }
}

function Reset-Deadline {
    # 켜거나 시각을 바꾸면 그다음에 오는 시각부터 (이미 지난 시각으로 바로 꺼지지 않게)
    $script:deadlineFired = [datetime]::MinValue
    $script:deadlineSince = Get-Date
}
function Get-DeadlineOcc {
    $now = Get-Date
    $todayAt = $now.Date.AddMinutes($script:deadlineMin)
    if ($now -ge $todayAt) { return $todayAt }
    return $todayAt.AddDays(-1)
}
function Update-Deadline {
    # 매일 정해진 시각에 끄기 (그 시각부터 4시간 안에만 실행)
    $script:deadlineWaiting = $false
    if ($ui.SwDeadline.IsChecked -ne $true -or $script:pending -ne 0 -or (Test-ForceAwake)) { return }
    $occ = Get-DeadlineOcc
    if (((Get-Date) - $occ).TotalHours -ge 4) { return }
    if ($script:deadlineFired -eq $occ -or $occ -lt $script:deadlineSince) { return }
    if ($ui.SwDeadlineWait.IsChecked -eq $true -and $script:running -and (Get-IdleSeconds) -lt $script:graceSec) {
        $script:deadlineWaiting = $true
        return
    }
    # 사람이 쓰는 중이면 손을 뗀 지 2분이 될 때까지 기다림
    if ((Get-UseIdle) -lt 120) {
        $script:deadlineWaiting = $true
        $script:userBusy = $true
        return
    }
    $script:deadlineFired = $occ
    Start-Pending $script:deadlineAction 60 'deadline'
}

function Update-Lock {
    # PC를 깨워 두는 동안 자리를 비우면 잠그기
    if ($ui.SwLock.IsChecked -ne $true) { return }
    $userIdle = [AIWatchdog.Native]::IdleMillis() / 1000.0
    if ($userIdle -lt 5) { $script:lockedThisAway = $false; return }
    if ($script:lockedThisAway -or -not $script:holding) { return }
    if ($userIdle -ge $script:lockMin * 60) {
        $script:lockedThisAway = $true
        [void][AIWatchdog.Native]::LockWorkStation()
        if ($ui.SwLockScreen.IsChecked -eq $true) { $script:screenTimer.Start() }
    }
}

# ---------------------------------------------------------------- 작업 기록과 알림
function Get-TodaySec {
    $key = (Get-Date).ToString('yyyy-MM-dd')
    if ($key -ne $script:todayKey) { $script:todayKey = $key; $script:todaySec = 0.0 }
    $live = 0.0
    if ($script:wasWorking) { $live = [math]::Max(0.0, ((Get-Date) - $script:workStart).TotalSeconds) }
    return ($script:todaySec + $live)
}
function Load-Today {
    $script:todayKey = (Get-Date).ToString('yyyy-MM-dd')
    $script:todaySec = 0.0
    try {
        if (Test-Path $sessionsPath) {
            foreach ($row in @(Import-Csv -Path $sessionsPath -Encoding UTF8)) {
                if ([string]$row.start -like "$($script:todayKey)*") { $script:todaySec += [double]$row.seconds }
            }
        }
    } catch {}
}
function Add-SessionLog([datetime]$beganAt, [datetime]$endedAt, [double]$sec, [string]$programs) {
    try {
        if (-not (Test-Path $sessionsPath)) { Set-Content -Path $sessionsPath -Value 'start,end,seconds,programs' -Encoding UTF8 }
        $csvLine = '{0},{1},{2},"{3}"' -f $beganAt.ToString('yyyy-MM-dd HH:mm:ss'), $endedAt.ToString('yyyy-MM-dd HH:mm:ss'), [int]$sec, ($programs -replace '"', '')
        Add-Content -Path $sessionsPath -Value $csvLine -Encoding UTF8
    } catch {}
    [void](Get-TodaySec)
    if ($beganAt.ToString('yyyy-MM-dd') -eq $script:todayKey) { $script:todaySec += $sec }
}
function Show-FinishNotice([double]$sec, [string]$programs) {
    $head = $(if ($programs) { (T 'notice.done') -f (Get-Subject $programs) } else { T 'hero.done' })
    $body = (T 'notice.worked') -f (Format-Duration $sec)
    if ($ui.SwAuto.IsChecked -eq $true) {
        $body += ' ' + ((T 'notice.auto') -f $script:idleMin, (Get-ActPhrase $script:action))
    } elseif ($ui.SwIdle.IsChecked -eq $true) {
        $body += ' ' + ((T 'notice.away') -f $script:awayMin, (Get-ActPhrase $script:awayAction))
    }
    if ($ui.SwNotify.IsChecked -eq $true) { $trayIcon.ShowBalloonTip(6000, $head, $body, [System.Windows.Forms.ToolTipIcon]::Info) }
    [void](Send-Push $head $body $false)
}
function Update-Session {
    $w = $script:running -and ((Get-IdleSeconds) -lt $script:graceSec)
    if ($w -and -not $script:wasWorking) { $script:sessionLabels = New-Object 'System.Collections.Generic.HashSet[string]' }
    if ($w) { foreach ($lbl in $script:activeLabels) { [void]$script:sessionLabels.Add([string]$lbl) } }
    if ($script:wasWorking -and -not $w) {
        $endAt = $(if ($script:lastCpu -gt $script:lastLocal) { $script:lastCpu } else { $script:lastLocal })
        if ($endAt -lt $script:workStart) { $endAt = Get-Date }
        $sec = ($endAt - $script:workStart).TotalSeconds
        $script:wasWorking = $false
        if ($sec -ge 60) {
            $programs = (@($script:sessionLabels) -join ', ')
            Add-SessionLog $script:workStart $endAt $sec $programs
            Show-FinishNotice $sec $programs
        }
    }
    $script:wasWorking = $w
}

# ---------------------------------------------------------------- 동작
function Invoke-Action([int]$a) {
    switch ($a) {
        1 { [void][AIWatchdog.Native]::PostMessage([IntPtr]0xFFFF, 0x0112, [IntPtr]0xF170, [IntPtr]2) }
        2 {
            [void][AIWatchdog.Native]::SetThreadExecutionState($ES_RELEASE)
            $script:holding = $false
            Save-Settings
            [void][AIWatchdog.Native]::SetSuspendState($false, $true, $false)
            Reset-Baseline          # 깨어난 뒤 CPU 기준을 다시 잡음
        }
        4 {
            [void][AIWatchdog.Native]::SetThreadExecutionState($ES_RELEASE)
            $script:holding = $false
            Save-Settings
            $ok = [AIWatchdog.Native]::SetSuspendState($true, $true, $false)
            if (-not $ok) {
                $script:hibOk = $false
                $script:lastError = T 'err.hibFail'
                $script:errorAt = Get-Date
                [void][AIWatchdog.Native]::SetSuspendState($false, $true, $false)
            }
            Reset-Baseline
        }
        3 {
            Save-Settings
            $script:reallyExit = $true
            Start-Process -FilePath 'shutdown.exe' -ArgumentList '/s', '/t', '0' -WindowStyle Hidden
        }
    }
}
$script:pendingWhy = ''
$script:pendingStart = Get-Date
function Start-Pending([int]$a, [int]$sec, [string]$why) {
    $script:pending = $a
    $script:pendingWhy = $why               # 'auto' | 'away' | 'deadline' = 자동 (입력이 생기면 취소), '' = 사람이 직접 누름
    $script:pendingStart = Get-Date
    Set-Pace
    $script:pendingTotal = $sec
    $script:deadline = (Get-Date).AddSeconds($sec)
    $script:remain = $sec
    Show-View 'main'
    Show-Window
    $window.Topmost = $true
    [System.Media.SystemSounds]::Exclamation.Play()
    Render
    [void]$ui.BtnCancel.Focus()
    if ($why) {
        $reason = T "push.reason.$why"
        [void](Send-Push 'AI Watchdog' ((T 'push.pending') -f $reason, $sec, (Get-ActPhrase $a)) $false)
    }
}
function Cancel-Pending {
    $script:pending = 0
    $script:pendingWhy = ''
    $window.Topmost = $false
    Render
}
function Update-Pending {
    if ($script:pending -eq 0) { return }
    # 자동으로 시작한 예고 중에 키보드·마우스를 만지면 취소. 손을 떼면 처음부터 다시 셈
    if ($script:pendingWhy) {
        # AI 가 다시 일해도 취소 (매일 끄기는 "AI 를 기다림"이 켜져 있을 때만)
        $aiBack = (Test-AiWorking) -and ($script:pendingWhy -ne 'deadline' -or $ui.SwDeadlineWait.IsChecked -eq $true)
        if ($aiBack -or (Get-UseIdle) -lt ((Get-Date) - $script:pendingStart).TotalSeconds - 1.5) {
            if ($script:pendingWhy -eq 'auto') { $script:armed = $true }
            if ($script:pendingWhy -eq 'deadline') { $script:deadlineFired = [datetime]::MinValue }
            Cancel-Pending
            return
        }
    }
    $script:remain = [int][math]::Ceiling(($script:deadline - (Get-Date)).TotalSeconds)
    if ($script:remain -le 0) {
        $a = $script:pending
        $script:pending = 0
        $window.Topmost = $false
        Invoke-Action $a
    }
}

# ---------------------------------------------------------------- 그리기
function Set-Ring([double]$frac, $brush) {
    $ui.RingArc.Stroke = $brush
    if ($frac -le 0.002) { $ui.RingArc.Data = $null; return }
    if ($frac -ge 0.998) {
        $ui.RingArc.Data = New-Object System.Windows.Media.EllipseGeometry((New-Object System.Windows.Point(100, 100)), 82, 82)
        return
    }
    $ang = $frac * 2 * [math]::PI
    $x = 100 + 82 * [math]::Sin($ang)
    $y = 100 - 82 * [math]::Cos($ang)
    $large = $(if ($frac -gt 0.5) { 1 } else { 0 })
    $inv = [System.Globalization.CultureInfo]::InvariantCulture
    $d = [string]::Format($inv, 'M 100,18 A 82,82 0 {0} 1 {1:0.##},{2:0.##}', $large, $x, $y)
    $ui.RingArc.Data = [System.Windows.Media.Geometry]::Parse($d)
}
function Set-Glow([bool]$on) {
    if ($on -eq $script:glowOn) { return }
    $script:glowOn = $on
    $prop = [System.Windows.UIElement]::OpacityProperty
    if ($on -and [System.Windows.SystemParameters]::ClientAreaAnimation) {
        $anim = New-Object System.Windows.Media.Animation.DoubleAnimation([double]0.3, [double]1.0, (New-Object System.Windows.Duration([TimeSpan]::FromSeconds(2.4))))
        $anim.AutoReverse = $true
        $anim.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
        $anim.EasingFunction = New-Object System.Windows.Media.Animation.SineEase
        $ui.Glow.BeginAnimation($prop, $anim)
    } else {
        $ui.Glow.BeginAnimation($prop, $null)
        $ui.Glow.Opacity = $(if ($on) { 0.7 } else { 0.0 })
    }
}
function Set-Hero([string]$big, [double]$size, [string]$small, [string]$title, [string]$desc) {
    $ui.BigText.Text = $big
    $ui.BigText.FontSize = $size
    $ui.SmallText.Text = $small
    $ui.SmallText.Visibility = $(if ($small) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed })
    $ui.StateTitle.Text = $title
    $ui.StateDesc.Text = $desc
}

function Render {
    $idle = Get-IdleSeconds
    $working = $script:running -and ($idle -lt $script:graceSec)
    $state = 'Off'
    $ui.BtnCancel.Visibility = [System.Windows.Visibility]::Collapsed
    $ui.BtnEndWake.Visibility = [System.Windows.Visibility]::Collapsed
    $enabledCount = @(Get-Enabled).Count
    $showAway = ($script:awayRemain -ge 0) -and (($script:awayLimit - $script:awayRemain) -ge 60)
    $netHold = Test-NetBusy

    if ($script:pending -ne 0) {
        $state = 'Rose'
        $r = [math]::Max(0, $script:remain)
        Set-Ring ($r / [double]$script:pendingTotal) $C.Rose
        $t = T "hero.pending.$($script:pending)"
        Set-Hero "$r" 52 ((T 'hero.pendingSmall') -f (Get-ActWord $script:pending)) $t (T 'hero.pendingDesc')
        $ui.BtnCancel.Visibility = [System.Windows.Visibility]::Visible
        Set-Glow $false
    }
    elseif (Test-ForceAwake) {
        $state = 'Lamp'
        $left = ($script:forceUntil - (Get-Date)).TotalSeconds
        Set-Ring ($left / $script:forceTotal) $C.Lamp
        Set-Hero (Format-Clock $left) 44 (T 'hero.left') (T 'hero.force') ((T 'hero.forceDesc') -f $script:forceUntil.ToString('t', $script:culture))
        $ui.BtnEndWake.Visibility = [System.Windows.Visibility]::Visible
        Set-Glow $true
    }
    elseif ($working) {
        $state = 'Lamp'
        Set-Ring 1 $C.Lamp
        $who = $(if ($script:activeLabels.Count -gt 0) { $script:activeLabels -join ', ' } else { 'AI' })
        if ($script:holding) { $d = (T 'hero.workingDesc') -f (Get-Subject $who) }
        else { $d = T 'hero.noHold' }
        Set-Hero (Format-Clock ((Get-Date) - $script:workStart).TotalSeconds) 44 (T 'hero.worked') (T 'hero.working') $d
        Set-Glow $script:holding
    }
    elseif ($script:autoRemain -ge 0) {
        $state = 'Moon'
        Set-Ring ($script:autoRemain / $script:autoLimit) $C.Moon
        if ($script:netBusy) { $d = T 'hero.waitNet' }
        elseif ($script:userBusy) { $d = T 'hero.waitUser' }
        else { $d = (T 'hero.leave') -f (Get-ActPhrase $script:action) }
        Set-Hero (Format-Clock $script:autoRemain) 44 ((T 'hero.until') -f (Get-ActWord $script:action)) (T 'hero.done') $d
        Set-Glow $false
    }
    elseif ($showAway) {
        $state = 'Moon'
        Set-Ring ($script:awayRemain / $script:awayLimit) $C.Moon
        Set-Hero (Format-Clock $script:awayRemain) 44 ((T 'hero.until') -f (Get-ActWord $script:awayAction)) (T 'hero.idleUser') ((T 'hero.leave') -f (Get-ActPhrase $script:awayAction))
        Set-Glow $false
    }
    elseif ($netHold) {
        $state = 'Lamp'
        Set-Ring 1 $C.Lamp
        Set-Hero ('{0:0.0}' -f ($script:netRate / 1MB)) 44 'MB/s' (T 'hero.download') (T 'hero.downloadDesc')
        Set-Glow $false
    }
    elseif ($enabledCount -eq 0) {
        Set-Ring 0 $C.Off
        Set-Hero (T 'hero.none') 30 '' (T 'hero.noTargets') (T 'hero.noTargetsDesc')
        Set-Glow $false
    }
    elseif (-not $script:running) {
        Set-Ring 0 $C.Off
        Set-Hero (T 'hero.off') 30 '' (T 'hero.offTitle') (T 'hero.offDesc')
        Set-Glow $false
    }
    else {
        $state = 'Moon'
        Set-Ring 0 $C.Moon
        if ($script:quietNow) {
            $d = (T 'rest.quiet') -f (Format-HM $script:quietFrom), (Format-HM $script:quietTo)
        } elseif ($script:awayBusy -eq 'cpu') {
            $d = (T 'rest.busy') -f $script:busyPct
        } elseif ($ui.SwAuto.IsChecked -eq $true) {
            $d = T "rest.auto.$($script:action)"
        } elseif ($ui.SwIdle.IsChecked -eq $true) {
            $d = (T 'notice.away') -f $script:awayMin, (Get-ActPhrase $script:awayAction)
        } else {
            $d = T 'rest.windows'
        }
        Set-Hero (T 'hero.idle') 30 '' (T 'hero.resting') $d
        Set-Glow $false
    }

    # 하단 안내
    if ($script:lastError) {
        $ui.Footer.Foreground = $C.Error
        $ui.Footer.Text = $script:lastError
    } else {
        $ui.Footer.Foreground = $C.Foot
        if ($script:view -ne 'main') {
            $ui.Footer.Text = T 'foot.saved'
        } else {
            if ($idle -gt 86400) { $foot = T 'foot.never' }
            else { $foot = (T 'foot.last') -f (Format-Span ([int]$idle)) }
            $today = Get-TodaySec
            if ($today -ge 60) { $foot += "`n" + ((T 'foot.today') -f (Format-Duration $today)) }
            if ($ui.SwDeadline.IsChecked -eq $true) {
                if ($script:deadlineWaiting) { $foot += "`n" + ((T 'foot.deadlineWait') -f (Get-ActPhrase $script:deadlineAction)) }
                else { $foot += "`n" + ((T 'foot.deadline') -f (Format-HM $script:deadlineMin), (Get-ActWord $script:deadlineAction)) }
            }
            $ui.Footer.Text = $foot
        }
    }

    # 트레이
    if ($state -ne $script:trayState) {
        $script:trayState = $state
        $trayIcon.Icon = $icons[$state]
    }
    $tip = 'AI Watchdog: ' + $ui.StateTitle.Text
    $trayIcon.Text = $tip.Substring(0, [math]::Min(63, $tip.Length))
}

# ---------------------------------------------------------------- 이벤트
$ui.TitleBar.Add_MouseLeftButtonDown({ try { $window.DragMove() } catch {} })
$ui.BtnMin.Add_Click({ $window.WindowState = [System.Windows.WindowState]::Minimized })
$ui.BtnClose.Add_Click({ $window.Close() })
$ui.BtnSettings.Add_Click({
    if ($script:view -eq 'main') { Show-View 'settings' } else { Show-View 'main' }
    Render
})
$ui.BtnManage.Add_Click({ Show-View 'targets'; Render })
$ui.BtnCancel.Add_Click({ Cancel-Pending })

$ui.BtnPickToggle.Add_Click({
    if ($ui.PickerPanel.Visibility -eq [System.Windows.Visibility]::Visible) {
        $ui.PickerPanel.Visibility = [System.Windows.Visibility]::Collapsed
    } else {
        $ui.PickerPanel.Visibility = [System.Windows.Visibility]::Visible
        $ui.TxtSearch.Text = ''
        Load-ProcList
        [void]$ui.TxtSearch.Focus()
    }
})
$ui.TxtSearch.Add_TextChanged({ Update-ProcFilter })
$ui.BtnPickAdd.Add_Click({ Add-Picked })
$ui.LstProcs.Add_MouseDoubleClick({ Add-Picked })

$script:screenTimer = New-Object System.Windows.Threading.DispatcherTimer
$script:screenTimer.Interval = [TimeSpan]::FromMilliseconds(900)
$script:screenTimer.Add_Tick({ $script:screenTimer.Stop(); Invoke-Action 1 })

$ui.BtnPower.Add_Click({
    if ($ui.PowerPop.IsOpen) { $ui.PowerPop.IsOpen = $false; return }
    if (((Get-Date) - $script:popClosedAt).TotalMilliseconds -lt 300) { return }   # 바깥 클릭으로 막 닫힌 경우
    $ui.PmWakeOff.IsEnabled = (Test-ForceAwake)
    $ui.PowerPop.IsOpen = $true
})
$ui.PowerPop.Add_Closed({ $script:popClosedAt = Get-Date })
$script:langPopClosedAt = [datetime]::MinValue
$ui.BtnLang.Add_Click({
    if ($ui.LangPop.IsOpen) { $ui.LangPop.IsOpen = $false; return }
    if (((Get-Date) - $script:langPopClosedAt).TotalMilliseconds -lt 300) { return }   # 바깥 클릭으로 막 닫힌 경우
    $ui.LangPop.IsOpen = $true
})
$ui.LangPop.Add_Closed({ $script:langPopClosedAt = Get-Date })
$ui.PmScreen.Add_Click({ $ui.PowerPop.IsOpen = $false; $script:screenTimer.Start() })
$ui.PmSleep.Add_Click({ $ui.PowerPop.IsOpen = $false; Start-Pending 2 5 })
$ui.PmHib.Add_Click({ $ui.PowerPop.IsOpen = $false; Start-Pending 4 5 })
$ui.PmShut.Add_Click({ $ui.PowerPop.IsOpen = $false; Start-Pending 3 10 })
$ui.PmWake30.Add_Click({ Set-ForceAwake 30 })
$ui.PmWake60.Add_Click({ Set-ForceAwake 60 })
$ui.PmWake120.Add_Click({ Set-ForceAwake 120 })
$ui.PmWakeOff.Add_Click({ Set-ForceAwake 0 })
$ui.BtnEndWake.Add_Click({ Set-ForceAwake 0 })

$ui.RbScreen.Add_Checked({ $script:action = 1; Mark-Changed })
$ui.RbSleep.Add_Checked({ $script:action = 2; Mark-Changed })
$ui.RbShut.Add_Checked({ $script:action = 3; Mark-Changed })
$ui.RbHib.Add_Checked({ $script:action = 4; Mark-Changed; Show-HibernateWarning })
$ui.RbAwaySleep.Add_Checked({ $script:awayAction = 2; Mark-Changed })
$ui.RbAwayHib.Add_Checked({ $script:awayAction = 4; Mark-Changed; Show-HibernateWarning })
$ui.RbAwayShut.Add_Checked({ $script:awayAction = 3; Mark-Changed })
$ui.RbThemeLight.Add_Checked({ if (-not $script:loading) { $script:themeMode = 'light'; Apply-Theme; Mark-Changed } })
$ui.RbThemeDark.Add_Checked({ if (-not $script:loading) { $script:themeMode = 'dark'; Apply-Theme; Mark-Changed } })
$ui.RbThemeSystem.Add_Checked({ if (-not $script:loading) { $script:themeMode = 'system'; Apply-Theme; Mark-Changed } })
$ui.RbDlSleep.Add_Checked({ $script:deadlineAction = 2; Mark-Changed })
$ui.RbDlHib.Add_Checked({ $script:deadlineAction = 4; Mark-Changed; Show-HibernateWarning })
$ui.RbDlShut.Add_Checked({ $script:deadlineAction = 3; Mark-Changed })
$ui.NetThMinus.Add_Click({ $script:netTh = [math]::Max(0.5, $script:netTh - 0.5); Mark-Changed })
$ui.NetThPlus.Add_Click({ $script:netTh = [math]::Min(50, $script:netTh + 0.5); Mark-Changed })
$ui.DeadlineMinus.Add_Click({ $script:deadlineMin = ($script:deadlineMin + 1410) % 1440; Reset-Deadline; Mark-Changed })
$ui.DeadlinePlus.Add_Click({ $script:deadlineMin = ($script:deadlineMin + 30) % 1440; Reset-Deadline; Mark-Changed })
$ui.QuietFromMinus.Add_Click({ $script:quietFrom = ($script:quietFrom + 1410) % 1440; Mark-Changed })
$ui.QuietFromPlus.Add_Click({ $script:quietFrom = ($script:quietFrom + 30) % 1440; Mark-Changed })
$ui.QuietToMinus.Add_Click({ $script:quietTo = ($script:quietTo + 1410) % 1440; Mark-Changed })
$ui.QuietToPlus.Add_Click({ $script:quietTo = ($script:quietTo + 30) % 1440; Mark-Changed })
$ui.LockMinus.Add_Click({ $script:lockMin = [math]::Max(1, $script:lockMin - $(if ($script:lockMin -gt 5) { 5 } else { 1 })); Mark-Changed })
$ui.LockPlus.Add_Click({ $script:lockMin = [math]::Min(60, $script:lockMin + $(if ($script:lockMin -ge 5) { 5 } else { 1 })); Mark-Changed })
$chipMap = @{ ChAwake = 'SwAwake'; ChNet = 'SwNet'; ChAway = 'SwIdle'; ChDeadline = 'SwDeadline'; ChLock = 'SwLock'; ChPush = 'SwPush' }
foreach ($chipName in $chipMap.Keys) {
    $ui[$chipName].Tag = $chipMap[$chipName]
    $ui[$chipName].Add_Checked({ param($s, $e) $ui[[string]$s.Tag].IsChecked = $true })
    $ui[$chipName].Add_Unchecked({ param($s, $e) $ui[[string]$s.Tag].IsChecked = $false })
}
$ui.TxtTopic.Add_LostFocus({ Mark-Changed })
$ui.TxtTgToken.Add_LostFocus({ Mark-Changed })
$ui.TxtTgChat.Add_LostFocus({ Mark-Changed })
$ui.BtnTgFind.Add_Click({ Find-TelegramChat })
$ui.RbPushTg.Add_Checked({ $script:pushProvider = 'telegram'; Mark-Changed })
$ui.RbPushNtfy.Add_Checked({ $script:pushProvider = 'ntfy'; Mark-Changed })
$ui.TxtServer.Add_LostFocus({ Mark-Changed })
$ui.BtnPushTest.Add_Click({
    $script:pushError = ''
    $ui.PushHint.Text = T 'push.sending'
    Update-UiNow
    $sent = Send-Push 'AI Watchdog' (T 'push.test') $true
    if ($sent) { $ui.PushHint.Text = T 'push.sent' }
    elseif ($script:pushProvider -eq 'telegram') {
        if (-not (Get-TgToken)) { $ui.PushHint.Text = T 'tg.needToken' }
        elseif (-not ($ui.TxtTgChat.Text.Trim())) { $ui.PushHint.Text = T 'tg.err.chat' }
        elseif ($script:pushError -and $null -ne $script:pushError.text) { $ui.PushHint.Text = Get-TgHint $script:pushError.code $script:pushError.text $false }
        else { $ui.PushHint.Text = T 'push.failedTg' }
    }
    else { $ui.PushHint.Text = T 'push.failed' }
    Mark-Changed
})
$ui.AwayMinus.Add_Click({ $script:awayMin = [math]::Max(5, $script:awayMin - 5); Mark-Changed })
$ui.AwayPlus.Add_Click({ $script:awayMin = [math]::Min(240, $script:awayMin + 5); Mark-Changed })

foreach ($swc in @($ui.SwAuto, $ui.SwAwake, $ui.SwDisplay, $ui.SwUser, $ui.SwGpu, $ui.SwMeters, $ui.SwIdle, $ui.SwNotify,
                   $ui.SwNet, $ui.SwDeadline, $ui.SwDeadlineWait, $ui.SwQuiet, $ui.SwLock, $ui.SwLockScreen, $ui.SwPush)) {
    $swc.Add_Checked({ Mark-Changed })
    $swc.Add_Unchecked({ Mark-Changed })
}
$ui.SwDeadline.Add_Checked({ if (-not $script:loading) { Reset-Deadline } })
$ui.SwStartup.Add_Checked({ if (-not $script:loading) { Set-Startup $true } })
$ui.SwStartup.Add_Unchecked({ if (-not $script:loading) { Set-Startup $false } })

$ui.IdleMinus.Add_Click({ $script:idleMin = [math]::Max(1, $script:idleMin - $(if ($script:idleMin -gt 10) { 5 } else { 1 })); Mark-Changed })
$ui.IdlePlus.Add_Click({ $script:idleMin = [math]::Min(240, $script:idleMin + $(if ($script:idleMin -ge 10) { 5 } else { 1 })); Mark-Changed })
$ui.CpuMinus.Add_Click({ $script:cpuTh = [math]::Max(0.5, $script:cpuTh - 0.5); Mark-Changed })
$ui.CpuPlus.Add_Click({ $script:cpuTh = [math]::Min(50, $script:cpuTh + 0.5); Mark-Changed })
$ui.GraceMinus.Add_Click({ $script:graceSec = [math]::Max(30, $script:graceSec - 30); Mark-Changed })
$ui.GracePlus.Add_Click({ $script:graceSec = [math]::Min(1800, $script:graceSec + 30); Mark-Changed })

$window.Add_KeyDown({
    param($s, $e)
    if ($e.Key -eq [System.Windows.Input.Key]::Escape) {
        if ($ui.PowerPop.IsOpen) { $ui.PowerPop.IsOpen = $false }
        elseif ($ui.LangPop.IsOpen) { $ui.LangPop.IsOpen = $false }
        elseif ($script:pending -ne 0) { Cancel-Pending }
        elseif ($script:view -ne 'main') { Show-View 'main'; Render }
    }
})

$window.Add_Closing({
    param($s, $e)
    if (-not $script:reallyExit) {
        $e.Cancel = $true
        if ($script:dirty) { Save-Settings }
        $window.Hide()
        if (-not $script:hideTipShown) {
            $script:hideTipShown = $true
            $trayIcon.ShowBalloonTip(4000, 'AI Watchdog', (T 'tray.hidden'), [System.Windows.Forms.ToolTipIcon]::Info)
        }
    }
})

$trayIcon.Add_MouseClick({
    param($s, $e)
    if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Left) { Show-Window }
})
$miOpen.Add_Click({ Show-Window })
$miWake60.Add_Click({ Set-ForceAwake 60 })
$miWakeOff.Add_Click({ Set-ForceAwake 0 })
$menu.Add_Opening({ $miWakeOff.Enabled = (Test-ForceAwake) })

$app = New-Object System.Windows.Application
$app.ShutdownMode = [System.Windows.ShutdownMode]::OnExplicitShutdown

function Exit-App {
    $script:reallyExit = $true
    $timer.Stop()
    [void][AIWatchdog.Native]::SetThreadExecutionState($ES_RELEASE)
    Save-Settings
    $trayIcon.Visible = $false
    $trayIcon.Dispose()
    $window.Close()
    $app.Shutdown()
}
$miExit.Add_Click({ Exit-App })
$app.Add_SessionEnding({ $script:reallyExit = $true; Save-Settings })

# ---------------------------------------------------------------- 타이머
# 창이 보이거나 곧 실행할 동작이 있으면 1초, AI 가 일하는 중·세는 중이면 5초, 아무 일 없으면 15초.
# (예전: 창이 숨어 있어도 1초마다 전부 계산하고 3초마다 프로세스 전체·WMI 를 훑음)
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(1)
function Set-Pace {
    $vis = $window.IsVisible -and $window.WindowState -ne [System.Windows.WindowState]::Minimized
    $busy = ($script:running -and (Get-IdleSeconds) -lt $script:graceSec) -or $script:autoRemain -ge 0 -or $script:awayRemain -ge 0 -or
        (Test-ForceAwake) -or (Test-NetBusy) -or $script:deadlineWaiting
    $sec = $(if ($vis -or $script:pending -ne 0) { 1 } elseif ($busy) { 5 } else { 15 })
    if ($timer.Interval.TotalSeconds -ne $sec) { $timer.Interval = [TimeSpan]::FromSeconds($sec) }
}
$window.Add_IsVisibleChanged({ Set-Pace })
$window.Add_StateChanged({ Set-Pace })
# 두 번째 실행이 "창을 열라"고 알리면 바로 엶 (매초 확인하지 않음)
[AIWatchdog.Signal]::OnSet($script:showEvent, $window.Dispatcher, [Action]{ Show-Window })
$timer.Add_Tick({
    try {
        $script:tick++
        $fast = ($timer.Interval.TotalSeconds -le 1)
        if (-not $fast -or ($script:tick % 3) -eq 1) {
            Update-Signals
            Update-Hold
        }
        if ($ui.SwNet.IsChecked -eq $true -or $window.IsVisible) { Update-Net }
        Update-Meters
        Update-Use
        Update-Session
        Update-Auto
        Update-Away
        Update-Deadline
        Update-Lock
        Update-Pending
        Render
        Set-Pace
        if ($script:dirty -and ($script:tick % 5) -eq 0) { Save-Settings }
        if ($script:themeMode -eq 'system' -and $window.IsVisible -and ($script:tick % 15) -eq 0 -and (Get-SystemTheme) -ne $script:themeEff) { Apply-Theme }
        if ($script:lastError -and ((Get-Date) - $script:errorAt).TotalSeconds -gt 10) { $script:lastError = '' }
    } catch {
        $script:lastError = (T 'err.generic') -f $_.Exception.Message
        $script:errorAt = Get-Date
    }
})

# ---------------------------------------------------------------- 시작
$script:hibOk = Test-Hibernate
Load-Settings
Apply-Theme
Build-LanguagePickers
Apply-Language $script:lang
if ($script:langMissing) { $script:lastError = T 'err.noLang'; $script:errorAt = (Get-Date).AddSeconds(20) }
Load-Today
Initialize-Meters
$script:loading = $false
Sync-Controls
Rebuild-AgentRows
Rebuild-TargetRows
Show-View 'main'
Render
$timer.Start()

if ($startInTray) {
    $window.WindowStartupLocation = [System.Windows.WindowStartupLocation]::Manual
    $area = [System.Windows.SystemParameters]::WorkArea
    $window.Left = $area.Right - 410
    $window.Top = [math]::Max($area.Top, $area.Bottom - 900)
} else {
    $window.Show()
}
[void]$app.Run()

[void][AIWatchdog.Native]::SetThreadExecutionState($ES_RELEASE)
try { $script:mutex.ReleaseMutex() } catch {}

}
catch {
    $detail = ($_ | Out-String)
    try { Set-Content -Path $logPath -Value $detail -Encoding UTF8 } catch {}
    $msgFatal = 'AI Watchdog could not start.'
    $msgLog = 'Details are in this file:'
    try { $msgFatal = T 'err.fatal'; $msgLog = T 'err.fatalLog' } catch {}
    [void][System.Windows.Forms.MessageBox]::Show(
        "$msgFatal`n`n$($_.Exception.Message)`n`n$msgLog`n$logPath",
        'AI Watchdog')
}
