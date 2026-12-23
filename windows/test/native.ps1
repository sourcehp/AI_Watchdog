# logic.test.ps1 이 부르는 윈도우 전용 시험: 앱의 C# 을 그대로 컴파일해 화면 켜 두기 감지와 대화 기록 읽기를 확인.
# 한 줄에 "이름=True/False" 로 찍음.
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot '..\AIWatchdog.ps1'), [ref]$null, [ref]$null)
foreach ($c in $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.CommandAst] -and $n.GetCommandName() -eq 'Add-Type' }, $true)) { . ([scriptblock]::Create($c.Extent.Text)) }

# 다른 프로세스가 화면을 켜 두라고 하면 보여야 하고, 끝나면 사라져야 함
"화면 켜 두기 요청이 없으면 False=$(-not [AIWatchdog.Native]::DisplayRequired())"
$cmd = 'Add-Type -Namespace W -Name N -MemberDefinition ''[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint f);''; [void][W.N]::SetThreadExecutionState(2147483650); Start-Sleep 60'
$p = Start-Process powershell -ArgumentList '-NoProfile', '-EncodedCommand', ([Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($cmd))) -PassThru -WindowStyle Hidden
$seen = $false; for ($i = 0; $i -lt 40 -and -not $seen; $i++) { Start-Sleep -Milliseconds 500; $seen = [AIWatchdog.Native]::DisplayRequired() }
"다른 앱이 화면을 켜 두면 감지=$seen"
Stop-Process -Id $p.Id -Force; Start-Sleep 2
"그 앱이 끝나면 감지도 끝남=$(-not [AIWatchdog.Native]::DisplayRequired())"

# 대화 기록 (사용자 폴더 대신 임시 폴더)
$tmp = Join-Path $env:TEMP ('awtest-' + [guid]::NewGuid()); New-Item -ItemType Directory -Force (Join-Path $tmp 'projects\p') | Out-Null
$env:CLAUDE_CONFIG_DIR = $tmp
[AIWatchdog.AiLogs]::Start()
$f = Join-Path $tmp 'projects\p\s.jsonl'
$fs = New-Object IO.FileStream($f, 'Create', 'Write', 'ReadWrite'); $w = New-Object IO.StreamWriter($fs); $w.AutoFlush = $true
function Line($type, $payload) { $w.WriteLine('{"timestamp":"' + [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ss.fffZ') + '","type":"' + $type + '","payload":{"type":"' + $payload + '"}}') }
function Last { Start-Sleep -Milliseconds 700; @([AIWatchdog.AiLogs]::Snapshot('claude') | Where-Object { $_ })[0] }
Line 'response_item' 'custom_tool_call'; $e = Last
"새 기록 파일을 읽음=$($null -ne $e -and $e.Tool)"
Line 'event_msg' 'token_count'; $e = Last
"토큰 집계 줄은 건너뜀=$($null -ne $e -and $e.Tool -and $e.Sub -eq 'custom_tool_call')"
Line 'event_msg' 'task_complete'; $e = Last
"파일을 연 채로 덧붙여도 읽음=$($null -ne $e -and $e.Sub -eq 'task_complete')"
$w.Close(); Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
exit 0
