#!/bin/bash
# 맥 앱의 "창을 닫아 둔 상태" 자원 사용량을 잼 (GitHub 맥 서버에서 실행).
# 사용: bench/mac-bench.sh <앱 경로> <이름> <초>
#  - 앱을 창 없이 켜고 30초 기다린 뒤, 두 상황을 각각 <초> 동안 잼
#    idle  : 감시 대상(claude)이 꺼져 있음
#    busy  : "claude" 라는 이름의 프로세스가 CPU 를 쓰는 중 (AI 작업 중으로 판정되는 상황)
#  - CPU 시간: 앱 + 화면(WebKit WebContent) 프로세스의 누적 CPU 시간 차이
#  - 깨우기: powermetrics 의 초당 idle wakeups (앱 + WebContent)
set -uo pipefail
APP="$1"; NAME="$2"; SEC="${3:-120}"
OUT="bench-out"; mkdir -p "$OUT"
SUP="$HOME/Library/Application Support/AIWatchdog"
mkdir -p "$SUP"
# 처음 실행 화면이 뜨지 않게 설정 파일을 미리 둠 (Claude 만 감시)
cat > "$SUP/settings.json" <<'J'
{"version":1,"lang":"en","targets":[{"id":"claude","enabled":true,"preset":true}],"auto":false,"away":false,"awake":true,"notify":false,"meters":true}
J
pkill -f "AI Watchdog.app" 2>/dev/null; sleep 1
before_wc=$(pgrep -f com.apple.WebKit.WebContent | sort)
# 새 판은 -startHidden, 옛 판은 3초 뒤 화면 스크립트로 창을 숨김
open -n "$APP" --args -startHidden YES -debugJS "window.webkit.messageHandlers.aw.postMessage({cmd:'hide'})"
sleep 30
APID=$(pgrep -f "$APP/Contents/MacOS/AIWatchdog" | head -1)
WCS=$(comm -13 <(echo "$before_wc") <(pgrep -f com.apple.WebKit.WebContent | sort) | tr '\n' ' ')
echo "app pid=$APID webcontent=$WCS"

cpu_of() {  # 누적 CPU 초 합계
  local total=0
  for p in "$@"; do
    t=$(ps -o time= -p "$p" 2>/dev/null | tr -d ' ')
    [ -z "$t" ] && continue
    total=$(python3 -c "
t='$t'.split(':'); s=0.0
for x in t: s=s*60+float(x)
print($total+s)")
  done
  echo "$total"
}

measure() {   # $1 = 상황 이름
  local c0 c1
  ps -o pid,time,command -p $APID $WCS
  c0=$(cpu_of $APID $WCS)
  sudo powermetrics --samplers tasks -i $((SEC*1000)) -n 1 > "$OUT/$NAME-$1-pm.txt" 2>"$OUT/$NAME-$1-pm.err"
  head -3 "$OUT/$NAME-$1-pm.err"
  c1=$(cpu_of $APID $WCS)
  ps -o pid,time,command -p $APID $WCS
  local wak
  wak=$(python3 - "$OUT/$NAME-$1-pm.txt" "$APID" $WCS <<'P'
import sys,re
path, pids = sys.argv[1], set(sys.argv[2:])
tot_w = 0.0; tot_i = 0.0; rows=[]
hdr=None
for line in open(path, errors='ignore'):
    if line.startswith('Name') and 'ID' in line:
        hdr=line; continue
    parts=line.split()
    if hdr and len(parts) > 4:
        # 이름에 공백이 있을 수 있어 ID 위치를 숫자로 찾음
        for i,p in enumerate(parts):
            if p in pids:
                nums=parts[i+1:]
                try:
                    # 열 순서: CPU ms/s, User%, Deadlines(<2ms), Deadlines(2-5ms), Wakeups (Intr), Wakeups (Pkg idle)
                    vals=[float(x) for x in nums[:6]]
                    tot_i += vals[4]; tot_w += vals[5]; rows.append(line.strip())
                except Exception: pass
                break
print(f"{tot_i:.2f} {tot_w:.2f}")
P
)
  grep -E "^Name|AIWatchdog|WebContent|ALL_TASKS" "$OUT/$NAME-$1-pm.txt" | head -8; wc -l "$OUT/$NAME-$1-pm.txt"
  echo "$NAME $1 cpu_sec=$(python3 -c "print(round($c1-$c0,3))") window_sec=$SEC intr_wakeups_per_sec=$(echo $wak | cut -d' ' -f1) pkg_idle_wakeups_per_sec=$(echo $wak | cut -d' ' -f2)" | tee -a "$OUT/summary.txt"
}

measure idle
echo "--- $NAME sample (idle)"
sample $APID 5 2>/dev/null > /tmp/sample.txt
sed -n '/Call graph/,/Total number in stack/p' /tmp/sample.txt | grep -E "^ +[0-9]+ Thread" | cut -c1-160 | head -20
echo "--- display link stack"; awk '/CVDisplayLink/{f=1} f{print} /^ +[0-9]+ Thread/ && f && !/CVDisplayLink/{exit}' /tmp/sample.txt | grep -oE "[A-Za-z_:<>~ ]+\(in [A-Za-z0-9_.]+\)" | awk '!seen[$0]++' | head -40
mkdir -p /tmp/fake && cp /usr/bin/yes /tmp/fake/claude
/tmp/fake/claude > /dev/null & FAKE=$!
sleep 20
measure busy
kill $FAKE 2>/dev/null
pkill -f "$APP/Contents/MacOS/AIWatchdog"
echo "--- $NAME debug.log"; tail -15 "$SUP/debug.log" 2>/dev/null; rm -f "$SUP/debug.log"
