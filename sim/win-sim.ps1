$src=Join-Path $PSScriptRoot '..\windows\AIWatchdog.ps1'
[Console]::OutputEncoding=[Text.Encoding]::UTF8
"PS $($PSVersionTable.PSVersion)"
$a=0.36;$b=0.0
"Max(0,0.36)=$([math]::Max(0,$a-$b)) type=$([math]::Max(0,$a-$b).GetType().Name)"
"Max(0,0.6)=$([math]::Max(0,0.6)) Max(0,3.7)=$([math]::Max(0,3.7)) Max(0,2.5)=$([math]::Max(0,2.5)) Max(0.0,0.36)=$([math]::Max(0.0,0.36))"
$st=@{prevCpu=0.0};$c=[pscustomobject]@{OwnCpu=[double]0.36}
"식 그대로: $([math]::Max(0, $c.OwnCpu - $st.prevCpu) * 100 / 5)"
"Min(100,[double]37.6)=$([math]::Min(100,[double]37.6))  Max(0,-500.5)=$([math]::Max(0,-500.5))"

$errs=$null;$ast=[System.Management.Automation.Language.Parser]::ParseFile($src,[ref]$null,[ref]$errs)
"구문 오류: $($errs.Count)"
$want='Get-NetIdleSeconds','Test-NetBusy','Test-QuietTime','Test-ForceAwake','Get-Enabled','Get-TState','Get-IdleSeconds','Split-Names','Reset-Baseline','Test-LogEnded','Get-LogWorking','Update-Signals','Update-Hold','Update-Auto','Update-Away','Get-DeadlineOcc','Update-Deadline','Update-Lock','Update-Session','Start-Pending','Cancel-Pending','Update-Pending'
foreach($f in $ast.FindAll({param($n)$n -is [System.Management.Automation.Language.FunctionDefinitionAst]},$true)){if($want -contains $f.Name){. ([scriptblock]::Create($f.Extent.Text))}}
# 실제 C# 프로세스 트리 코드를 그대로 컴파일 (사용량 읽기만 시험값)
$txt=[IO.File]::ReadAllText($src);$a=$txt.IndexOf('// 감시 대상 프로그램 하나의 측정값');$b=$txt.IndexOf('// AI 대화 기록 감시 (맥판')
$cs="using System;using System.Collections.Generic;using System.Runtime.InteropServices;namespace AIWatchdog{"+$txt.Substring($a,$b-$a)+@'
public class LogEntry{public double T;public string Type="",Sub="",Stop="";public bool Tool;}
public static class AiLogs{public static LogEntry[] L=new LogEntry[0];public static bool Has(string k){return true;}public static LogEntry[] Snapshot(string k){return L;}}
public static class Native{public static double Idle;public static double IdleMillis(){return Idle*1000;}public static uint SetThreadExecutionState(uint f){return 0;}public static bool LockWorkStation(){return true;}}
'@+"}"
$cs=$cs.Replace('public static void Take() {','public static Dictionary<int,double> Fake=new Dictionary<int,double>(); public static void Put(int p,int pp,string n,double c){name[p]=n;parent[p]=pp;Fake[p]=c;List<int> l;if(!kids.TryGetValue(pp,out l)){l=new List<int>();kids[pp]=l;}l.Add(p);} public static void Clear(){name.Clear();parent.Clear();kids.Clear();usage.Clear();Fake.Clear();} public static void Take(){} static void OldTake() {').Replace('static double[] Usage(int pid) {','static double[] Usage(int pid) { double f; Fake.TryGetValue(pid,out f); return new double[]{f,1e8}; } static double[] OldUsage(int pid) {')
Add-Type -TypeDefinition $cs -IgnoreWarnings
$LOG_FRESH=10;$LOG_REQUEST=900;$LOG_TOOL=1800;$LOG_OTHER=120;$ES_HOLD=0;$ES_HOLD_DISPLAY=0;$ES_RELEASE=0
$helperNames=@('conhost','crashpad_handler','werfault','openconsole');$shellNames=@('cmd','powershell','pwsh','bash','sh','wsl','git-bash')
function Get-Date{$script:simNow};function Render{};function Set-Pace{};function Show-View($v){};function Show-Window{};function Read-GpuByPid{@{}}
function T($k){$k};function Get-ActPhrase($a){"$a"};function Send-Push{$true};function Add-SessionLog($b,$e,$s,$p){Say "작업 기록 $([int]$s)s"};function Show-FinishNotice{}
function Update-AgentRows($e,$n){$script:activeLabels=@('AI')}
function Say($s){"  $($script:simNow.ToString('HH:mm:ss')) (+$([math]::Round(($script:simNow-$script:t0).TotalMinutes,1))분) $s"|Out-Host}
function Invoke-Action($a){Say "*** 실행: $(@{1='화면';2='절전';3='종료';4='최대절전'}[$a])";$script:stop=$true}
function Sim($title,$opt,$target,$min,$w,$start='2026-12-23 20:00:00'){
 "`n## [윈도우] $title"|Out-Host
 $script:simNow=[datetime]$start;$script:t0=$script:simNow;$script:stop=$false
 $u=@{};foreach($k in 'SwAwake','SwNet','SwIdle','SwDeadlineWait','SwNotify'){$u[$k]=@{IsChecked=$true}};foreach($k in 'SwAuto','SwDisplay','SwGpu','SwMeters','SwDeadline','SwQuiet','SwLock','SwLockScreen'){$u[$k]=@{IsChecked=$false}}
 foreach($k in $opt.Keys){if($k -like 'Sw*'){$u[$k].IsChecked=$opt[$k]}}
 $btn=[pscustomobject]@{};$btn|Add-Member ScriptMethod Focus {$true};$u.BtnCancel=$btn;$script:ui=$u;$script:window=[pscustomobject]@{IsVisible=$false;Topmost=$false}
 $mv=[datetime]::MinValue
 $script:targets=@($target);$script:tstate=@{};$script:rowRefs=@{};$script:lastCpu=$mv;$script:lastLocal=$mv;$script:lastNet=$mv;$script:workStart=$simNow;$script:running=$false;$script:holding=$false;$script:armed=$false;$script:pending=0;$script:pendingWhy='';$script:forceUntil=$mv;$script:deadlineFired=$mv;$script:wasWorking=$false;$script:sessionLabels=New-Object 'System.Collections.Generic.HashSet[string]'
 $script:idleMin=10;$script:cpuTh=5;$script:graceSec=120;$script:action=2;$script:awayMin=30;$script:awayAction=2;$script:deadlineMin=120;$script:deadlineAction=3;$script:quietFrom=540;$script:quietTo=1080;$script:lockMin=5;$script:lockedThisAway=$false;$script:hist=''
 $acc=@{};$last=0;$t=0
 while($t -lt $min*60 -and -not $script:stop){
  $script:simNow=$t0.AddSeconds($t);$x=& $w $t;[AIWatchdog.Native]::Idle=$x.idle;$script:cpuNow=$x.cpu
  $n0=([DateTimeOffset]$t0).ToUnixTimeMilliseconds()/1000.0
  [AIWatchdog.AiLogs]::L=[AIWatchdog.LogEntry[]]@($x.logs|?{$_}|%{$l=New-Object AIWatchdog.LogEntry;$l.T=$n0+$_[0];$l.Type=$_[1];$l.Sub=$_[2];$l.Tool=$_[3];$l})
  [AIWatchdog.Procs]::Clear();foreach($p in $x.procs){$acc[$p[0]]=[double]$acc[$p[0]]+$p[3]/100*($t-$last);[AIWatchdog.Procs]::Put($p[0],$p[1],$p[2],$acc[$p[0]])};$last=$t
  $pp=$script:pending
  if($script:dbg -and $t -lt 20){Update-Signals;$i=[AIWatchdog.Procs]::Target([string[]]@(Split-Names $target.names),$helperNames,$shellNames);"dbg t=$t own=$($i.OwnCpu) shell=$($i.ShellCpu) pct=$($script:tstate[$target.id]|ConvertTo-Json -Compress -Depth 1)"|Out-Host}
  Update-Signals;Update-Hold;Update-Session;Update-Auto;Update-Away;Update-Deadline;Update-Lock;Update-Pending
  $m=if($script:running -and (Get-IdleSeconds) -lt $script:graceSec){'작업 중'}else{'쉬는 중'};if($m -ne $script:hist){Say "판정: $m";$script:hist=$m}
  if($pp -eq 0 -and $script:pending){Say "예고 시작 ($($script:pendingWhy))"}
  $t+=$(if($script:pending){1}else{5})}
}
$claude=@{id='claude';label='Claude';names='claude';mode='cpu';logs='claude';enabled=$true};$codex=@{id='codex';label='Codex';names='codex';mode='cpu';logs='codex';enabled=$true};$cursor=@{id='cursor';label='Cursor';names='Cursor';mode='cpu';enabled=$true}
$C=@(,@(10,1,'claude',0.5))
Sim '정상: 작업 중 사용자 부재, auto' @{SwAuto=$true} $claude 60 {param($t)@{idle=$t;cpu=5;procs=$C;logs=@(,$(if($t -lt 600){@(($t-2),'assistant','',$true)}else{@(600,'system','turn_duration',$false)}))}}
Sim '사용자가 계속 쓰는 중' @{SwAuto=$true} $claude 60 {param($t)@{idle=$t%20;cpu=5;procs=$C;logs=@(,$(if($t -lt 600){@(($t-2),'assistant','',$true)}else{@(600,'system','turn_duration',$false)}))}}
Sim '예고 중 AI 재시작' @{SwAuto=$true} $claude 60 {param($t)if($script:pending){$script:re=$true};@{idle=$t;cpu=5;procs=$C;logs=@(,$(if($t -lt 600 -or $script:re){@(($t-1),'assistant','',$true)}else{@(600,'system','turn_duration',$false)}))}}
Sim 'Codex 12분 명령' @{SwAuto=$true} $codex 40 {param($t)@{idle=$t;cpu=5;procs=@(,@(20,1,'codex',0.5));logs=@(,$(if($t -lt 720){@(0,'response_item','function_call',$true)}else{@(720,'event_msg','task_complete',$false)}))}}
Sim 'AI 2시간 작업, auto 끔, 자리비움 30분' @{} $claude 150 {param($t)@{idle=$t;cpu=5;procs=$C;logs=@(,$(if($t -lt 7200){@(($t-2),'assistant','',$true)}else{@(7200,'system','turn_duration',$false)}))}}
Sim '영화 CPU 9%' @{} $claude 60 {param($t)@{idle=$t;cpu=9;procs=$C;logs=@()}}
Sim '렌더링 중 CPU 한 번 하락' @{} $claude 60 {param($t)@{idle=$t;cpu=$(if($t -ge 2400 -and $t -lt 2410){20}else{90});procs=$C;logs=@()}}
Sim '매일 끄기 02:00, 05:00 재부팅' @{SwDeadline=$true} $claude 60 {param($t)@{idle=$t;cpu=5;procs=$C;logs=@()}} '2026-12-24 05:00:00'
Sim 'MCP 서버를 cmd /c npx 로 띄움, 하나가 1.5% 사용 (AI 는 쉼)' @{} $claude 20 {param($t)@{idle=$t%20;cpu=5;procs=@(@(10,1,'claude',0.5),@(11,10,'cmd',0),@(12,11,'node',1.5));logs=@()}}
Sim 'Cursor 쉬는 중: 프로세스 12개가 각 0.6%' @{} $cursor 20 {param($t)@{idle=$t%20;cpu=5;procs=@(1..12|%{,@((30+$_),1,'cursor',0.6)});logs=@()}}

Sim 'Cursor 가 8% 로 10분 작업 (기준 5%)' @{} $cursor 20 {param($t)@{idle=$t%20;cpu=5;procs=@(,@(30,1,'cursor',$(if($t -lt 600){8}else{0.2})));logs=@()}}
Sim 'Cursor 가 15% 로 10분 작업 (기준 5%)' @{} $cursor 20 {param($t)@{idle=$t%20;cpu=5;procs=@(,@(30,1,'cursor',$(if($t -lt 600){15}else{0.2})));logs=@()}}
Sim 'Claude 가 셸로 6% 짜리 명령 실행 (기준 1%)' @{} $claude 20 {param($t)@{idle=$t%20;cpu=5;procs=@(@(10,1,'claude',0.5),@(11,10,'bash',0),@(12,11,'node',6));logs=@()}}
