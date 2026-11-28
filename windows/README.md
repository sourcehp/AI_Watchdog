# AI Watchdog for Windows

AI 프로그램이 일하는 동안 PC를 깨워 두고, 일이 끝나면 화면 끄기·절전·최대 절전·종료를 합니다.
PowerShell 5.1 + WPF 스크립트 하나로 돌아갑니다 (설치 없음).

## 실행
`AIWatchdog.bat` 더블클릭. 창을 닫아도 트레이에서 계속 지켜봅니다. `lang` 폴더를 같은 곳에 두세요.
`AIWatchdog.ps1` 은 **UTF-8 (BOM 포함)** 으로 저장해야 한글이 깨지지 않습니다.

## 맥 버전과 맞춘 동작 (2026-11-28)
- **키보드·마우스를 쓰는 중이면 자동으로 끄지 않음** (끌 수 없는 규칙). 자동 예고 중에 입력이 생기면 예고가 저절로 취소되고, 손을 떼면 다시 셉니다. 매일 끄기도 2분 동안 입력이 없을 때까지 기다립니다.
- **대화 기록으로 AI 작업 판정**: Claude Code(`%USERPROFILE%\.claude\projects`)·Codex(`%USERPROFILE%\.codex\sessions`) 기록이 있으면,
  앱이 켜져 있기만 하거나 대화를 열 때 MCP 서버가 뜨는 것은 작업으로 보지 않고, 실제로 AI 가 일하는 동안만 "AI 작업 중"으로 봅니다.
  셸(cmd·PowerShell·bash)에서 실행한 명령이 CPU 를 쓰면 "명령 실행 중".
- **가볍게 돌기**: 창이 숨어 있으면 측정 주기 1초 → 5초(작업 중·세는 중) / 15초(아무 일 없음).
  프로세스 목록은 Toolhelp 스냅숏 한 번으로 훑고, CPU·메모리는 감시 대상 트리에만 읽습니다 (예전: 3초마다 Get-Process 전체 + WMI).
  GPU 카운터·사용량 막대·테마 확인은 창이 보일 때만 (GPU 감시가 켜져 있고 대상이 실행 중일 때 제외).

## 맥에만 있는 것
시스템·팬·토큰 탭, 앱 안 업데이트.

## 파일
- 설정: `%APPDATA%\AIWatchdog.json`, 작업 기록: `sessions.csv`, 오류: `%APPDATA%\AIWatchdog-error.log`, 휴대폰 알림 기록: `%APPDATA%\AIWatchdog-push.log`
- `AIWatchdog-netcheck.bat`: 텔레그램 접속이 안 될 때 네트워크를 점검해 `netcheck.txt` 를 남깁니다.
