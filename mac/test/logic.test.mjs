import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
const L = createRequire(import.meta.url)('../Resources/ui/logic.js');

const base = (over = {}) => ({
  targets: [{ id: 'claude', label: 'Claude', names: 'claude', mode: 'cpu', enabled: true }],
  cpuTh: 5, graceSec: 120, idleMin: 10, action: 2,
  auto: true, awake: true, display: false, userIdle: true, ...over,
});
// claude 프로세스(pid 10)가 cpuSec 만큼 쓴 상태의 샘플
const smp = (cpuSec, extra = [], userIdleSec = 9999) => ({
  procs: [{ pid: 10, ppid: 1, name: 'Claude', cpuSec, mem: 1e8 },
          { pid: 11, ppid: 10, name: 'Claude Helper (Renderer)', cpuSec: 0, mem: 1e7 }, ...extra],
  userIdleSec, netBytes: 0, memTotal: 16e9, memUsed: 8e9, cpuPct: 10,
});
// t초부터 매초 cpuPerSec 비율로 일하는 샘플을 n번 넣음
function run(st, t0, n, cpuPerSec, userIdle = 9999) {
  let cpu = st._cpu ?? 0, last;
  for (let i = 0; i < n; i++) {
    cpu += cpuPerSec;
    L.ingest(st, smp(cpu, [], userIdle), t0 + i);
    last = L.step(st, t0 + i);
  }
  st._cpu = cpu;
  return last;
}

test('workingHoldsAwake', () => {
  const st = L.createState(base());
  const r = run(st, 1000, 5, 0.5);         // 50% CPU
  assert.equal(r.hold, true);
  assert.equal(L.view(st, 1004).mode, 'working');
});

test('notArmedWithoutWork', () => {
  const st = L.createState(base());
  const r = run(st, 1000, 2000, 0);        // 켜져 있지만 일 안 함
  assert.equal(r.hold, false);
  assert.equal(st.pending, null);
});

test('countdownFiresAfterIdle', () => {
  const st = L.createState(base());
  run(st, 1000, 5, 0.5);
  let alert = false, fired = null;
  for (let t = 1005; t < 1005 + 120 + 600 + 40; t++) {
    L.ingest(st, smp(st._cpu), t);
    const r = L.step(st, t);
    if (r.alert) { alert = true; assert.equal(st.pending.kind, 'sleep'); assert.equal(st.pending.total, 30); }
    if (r.fire) fired = { kind: r.fire, t };
  }
  assert.ok(alert);
  assert.equal(fired.kind, 'sleep');
  assert.ok(fired.t >= 1004 + 120 + 600 + 30);
});

test('screenActionImmediate', () => {
  const st = L.createState(base({ action: 1 }));
  run(st, 1000, 5, 0.5);
  let fired = null;
  for (let t = 1005; t < 1005 + 730; t++) {
    L.ingest(st, smp(st._cpu), t);
    const r = L.step(st, t);
    if (r.fire && !fired) fired = { kind: r.fire, t };
  }
  assert.equal(fired.kind, 'screen');
  // CPU 를 최근 10초 평균으로 보므로 마지막 작업 시각이 최대 10초 늦게 잡힘
  assert.ok(fired.t <= 1004 + 10 + 120 + 600 + 1);
  assert.equal(st.pending, null);
});

test('userBusyDelays', () => {
  const st = L.createState(base());
  run(st, 1000, 5, 0.5);
  let fired = null;
  for (let t = 1005; t < 1005 + 900; t++) {
    L.ingest(st, smp(st._cpu, [], 3), t);   // 사용자가 계속 입력 중
    const r = L.step(st, t);
    if (r.fire || r.alert) fired = t;
  }
  assert.equal(fired, null);
  assert.equal(st.userBusy, true);
});

test('childProcessCounts', () => {
  const st = L.createState(base());
  let child = 0;
  for (let t = 1000; t < 1005; t++) {
    child += 0.2;                          // node 하위 프로세스가 20% 사용
    L.ingest(st, smp(0, [{ pid: 20, ppid: 10, name: 'node', cpuSec: child, mem: 1e7 }]), t);
    L.step(st, t);
  }
  assert.ok(L.idleSeconds(st, 1004) < 2);
});

test('helperCountsAsOwn', () => {
  const st = L.createState(base());
  let h = 0;
  for (let t = 1000; t < 1005; t++) {
    h += 0.3;
    const s = smp(0); s.procs[1].cpuSec = h;   // 렌더러 헬퍼가 일함
    L.ingest(st, s, t); L.step(st, t);
  }
  assert.ok(st.t.claude.pct >= 5);
});

test('aliveModeCounts', () => {
  const st = L.createState(base({ targets: [{ id: 'py', label: 'Py', names: 'python3, python', mode: 'alive', enabled: true }] }));
  for (let t = 1000; t < 1003; t++) {
    L.ingest(st, { procs: [{ pid: 5, ppid: 1, name: 'Python3', cpuSec: 0, mem: 0 }], userIdleSec: 9999, netBytes: 0 }, t);
    var r = L.step(st, t);
  }
  assert.equal(r.hold, true);
});

test('resetAfterWake', () => {
  const st = L.createState(base());
  run(st, 1000, 3, 0);
  L.resetBaseline(st);
  L.ingest(st, smp(500), 5000);            // 잠든 사이 누적된 큰 값
  assert.equal(st.t.claude.pct, 0);
  assert.ok(L.idleSeconds(st, 5000) > 1000);
});

test('forceAwake', () => {
  const st = L.createState(base());
  L.setForce(st, 30, 1000);
  assert.equal(L.step(st, 1000).hold, true);
  assert.equal(L.view(st, 1000).mode, 'force');
  assert.equal(L.step(st, 1000 + 1801).hold, false);
});

test('finishedSessionReported', () => {
  const st = L.createState(base({ auto: false }));
  run(st, 1000, 120, 0.5);                 // 2분 작업
  let fin = null;
  for (let t = 1120; t < 1300; t++) { L.ingest(st, smp(st._cpu), t); const r = L.step(st, t); if (r.finished) fin = r.finished; }
  assert.ok(fin && fin.sec >= 110);
  assert.equal(fin.programs, 'Claude');
});

// ---- 실제 측정(2026-11-17)에서 나온 거짓 "작업 중" ----
// Claude 앱은 쉬고 있어도 프로세스가 많음: claude CLI 세션 여러 개(각 ~1%, 가끔 10% 반짝), 헬퍼·렌더러(~1~2%).
function idleCrowd(t) {
  const procs = [{ pid: 10, ppid: 1, name: 'Claude', cpuSec: t * 0.01, mem: 1e8 }];
  for (let i = 0; i < 6; i++) {           // 쉬는 claude CLI 세션 6개: 1%/초 + 10초마다 10% 반짝
    const spikes = Math.floor((t + i * 3) / 10);
    procs.push({ pid: 100 + i, ppid: 10, name: 'claude', cpuSec: t * 0.01 + spikes * 0.1, mem: 1e8 });
  }
  procs.push({ pid: 200, ppid: 10, name: 'Claude Helper (Renderer)', cpuSec: t * 0.024, mem: 1e8 });
  procs.push({ pid: 201, ppid: 10, name: 'Claude Helper', cpuSec: t * 0.012, mem: 1e8 });
  return procs;
}

test('manyIdleProcessesStayIdle', () => {
  const st = L.createState(base({ auto: false }));
  let r;
  for (let t = 1000; t < 1300; t++) {
    L.ingest(st, { procs: idleCrowd(t - 1000), userIdleSec: 9999 }, t);
    r = L.step(st, t);
  }
  assert.equal(st.t.claude.status, 'idle');
  assert.equal(r.hold, false);
  assert.equal(L.view(st, 1299).mode, 'idle');
});

test('helperSpawnedGitIsNotACommand', () => {
  const st = L.createState(base({ auto: false }));
  let r;
  for (let t = 1000; t < 1300; t++) {
    const procs = idleCrowd(t - 1000);
    if (t % 20 === 0) procs.push({ pid: 5000 + t, ppid: 201, name: 'git', cpuSec: 0.02, mem: 1e6 });   // 헬퍼가 git 을 자주 띄움
    L.ingest(st, { procs, userIdleSec: 9999 }, t);
    r = L.step(st, t);
  }
  assert.notEqual(st.t.claude.status, 'cmd');
  assert.equal(r.hold, false);
});

test('oneBusySessionAmongIdleCounts', () => {
  const st = L.createState(base({ auto: false }));
  let busy = 0, r;
  for (let t = 1000; t < 1020; t++) {
    busy += 0.15;                           // 일하는 세션 하나: 15%
    const procs = idleCrowd(t - 1000);
    procs.push({ pid: 300, ppid: 10, name: 'claude', cpuSec: busy, mem: 1e8 });
    L.ingest(st, { procs, userIdleSec: 9999 }, t);
    r = L.step(st, t);
  }
  assert.equal(st.t.claude.status, 'working');
  assert.equal(r.hold, true);
});

test('terminalCommandUnderSessionCounts', () => {
  const st = L.createState(base({ auto: false }));
  let r;
  for (let t = 1000; t < 1010; t++) {
    const procs = idleCrowd(t - 1000);
    procs.push({ pid: 400, ppid: 100, name: 'zsh', cpuSec: 0, mem: 1e6 });
    if (t >= 1005) procs.push({ pid: 401, ppid: 400, name: 'npm', cpuSec: 0, mem: 1e6 });   // 세션이 명령을 실행
    L.ingest(st, { procs, userIdleSec: 9999 }, t);
    r = L.step(st, t);
  }
  assert.equal(st.t.claude.status, 'cmd');
  assert.equal(r.hold, true);
});

test('manySmallChildrenAreNotACommand', () => {
  // MCP 서버 같은 하위 프로세스 8개가 각각 0.3%씩: 합치면 2.4% 이지만 아무 일도 안 하는 중
  const st = L.createState(base({ auto: false }));
  let r;
  for (let t = 1000; t < 1300; t++) {
    const procs = idleCrowd(t - 1000);
    for (let i = 0; i < 8; i++) procs.push({ pid: 500 + i, ppid: 100, name: 'node', cpuSec: (t - 1000) * 0.003, mem: 1e7 });
    L.ingest(st, { procs, userIdleSec: 9999 }, t);
    r = L.step(st, t);
  }
  assert.equal(st.t.claude.status, 'idle');
  assert.equal(r.hold, false);
});

// ---- AI 대화 기록으로 판정 (Claude Code ~/.claude/projects, Codex ~/.codex/sessions) ----
// Swift 가 보내는 것: 최근 바뀐 기록 파일마다 "시각이 찍힌 마지막 줄" {t, type, sub, stop, tool}
const claudeLogs = (over = {}) => base({ auto: false, targets: [{ id: 'claude', label: 'Claude', names: 'claude', mode: 'cpu', logs: 'claude', enabled: true }], ...over });
const busyRenderer = t => {   // 창을 그리느라 바쁜 Claude (AI 는 쉬는 중)
  const procs = idleCrowd(t);
  procs.find(p => p.name === 'Claude Helper (Renderer)').cpuSec = t * 0.3;   // 30%
  return procs;
};
function runLogs(st, t0, n, entriesAt) {
  let r;
  for (let i = 0; i < n; i++) {
    const t = t0 + i;
    L.ingest(st, { procs: busyRenderer(t - t0), userIdleSec: 9999, aiLogs: { claude: entriesAt(t) } }, t);
    r = L.step(st, t);
  }
  return r;
}

test('logWorkingRules', () => {
  const now = 10000;
  const w = (e) => L.logWorking([e], now).working;
  assert.equal(w({ t: now - 5, type: 'attachment' }), true);                                   // 방금 쓴 줄
  assert.equal(w({ t: now - 5, type: 'system', sub: 'stop_hook_summary' }), false);            // 턴 끝
  assert.equal(w({ t: now - 5, type: 'assistant', stop: 'end_turn' }), false);                 // 답 끝
  assert.equal(w({ t: now - 300, type: 'api-request' }), true);                                // 모델이 길게 생각
  assert.equal(w({ t: now - 1000, type: 'api-request' }), false);                              // 15분 넘으면 멈춘 것
  assert.equal(w({ t: now - 600, type: 'assistant', stop: 'tool_use', tool: true }), true);    // 도구 실행 중
  assert.equal(w({ t: now - 2000, type: 'assistant', stop: 'tool_use', tool: true }), false);
  assert.equal(w({ t: now - 300, type: 'user' }), false);                                      // 2분 넘게 아무것도 없음
  assert.equal(w({ t: now - 5, type: 'event_msg', sub: 'task_complete' }), false);             // Codex 턴 끝
  assert.equal(L.logWorking([{ t: now - 5, type: 'system', sub: 'stop_hook_summary' }, { t: now - 2, type: 'api-request' }], now).count, 1);
});

test('claudeOpenButNoAiWorkIsIdle', () => {
  // 렌더러가 30%를 써도, 대화 기록상 모든 세션이 턴을 마쳤으면 쉬는 중
  const st = L.createState(claudeLogs());
  const r = runLogs(st, 1000, 200, () => [{ t: 900, type: 'system', sub: 'stop_hook_summary' }, { t: 950, type: 'assistant', stop: 'end_turn' }]);
  assert.equal(st.t.claude.status, 'idle');
  assert.equal(r.hold, false);
});

test('claudeAiWorkingFromLogs', () => {
  const st = L.createState(claudeLogs());
  // 한 세션이 모델 응답을 기다리는 중(3분째), 다른 세션은 쉼
  const r = runLogs(st, 1000, 5, t => [{ t: t - 180, type: 'api-request' }, { t: 900, type: 'system', sub: 'stop_hook_summary' }]);
  assert.equal(st.t.claude.status, 'ai');
  assert.equal(r.hold, true);
  assert.deepEqual(st.activeLabels, ['Claude']);
});

test('claudeTurnEndThenGraceThenIdle', () => {
  const st = L.createState(claudeLogs());
  runLogs(st, 1000, 30, t => [{ t: t - 1, type: 'assistant', stop: 'tool_use', tool: true }]);   // 30초 일함
  let r = runLogs(st, 1030, 60, () => [{ t: 1030, type: 'system', sub: 'stop_hook_summary' }]);  // 턴 끝
  assert.equal(st.t.claude.status, 'idle');
  assert.equal(r.hold, true);                                  // 유예 2분 동안은 깨워 둠
  r = runLogs(st, 1090, 120, () => [{ t: 1030, type: 'system', sub: 'stop_hook_summary' }]);
  assert.equal(r.hold, false);
});

test('targetWithoutLogsStillUsesCpu', () => {
  // aiLogs 에 그 앱 기록이 없으면(예: Cursor) 예전처럼 CPU 로 판정
  const st = L.createState(base({ auto: false, targets: [{ id: 'cursor', label: 'Cursor', names: 'cursor', mode: 'cpu', enabled: true }] }));
  let c = 0, r;
  for (let t = 1000; t < 1010; t++) {
    c += 0.3;
    L.ingest(st, { procs: [{ pid: 1, ppid: 0, name: 'Cursor', cpuSec: c, mem: 1 }], userIdleSec: 9999, aiLogs: { claude: [] } }, t);
    r = L.step(st, t);
  }
  assert.equal(st.t.cursor.status, 'working');
  assert.equal(r.hold, true);
});

test('claudeNotRunningIgnoresLogs', () => {
  const st = L.createState(claudeLogs());
  L.ingest(st, { procs: [], userIdleSec: 9999, aiLogs: { claude: [{ t: 999, type: 'api-request' }] } }, 1000);
  assert.equal(st.t.claude.status, 'off');
  assert.equal(L.step(st, 1000).hold, false);
});

// ---- 실측(2026-11-17 01:45): 대화를 열면 Claude Code 가 MCP 서버(npm exec @playwright/mcp …)를 켜며 CPU 를 씀 ----
// 기록으로 판정하는 앱은 "AI 세션이 셸로 실행한 명령"만 명령으로 셈.
function withSession(t, extra) {
  const procs = idleCrowd(t);   // pid 100~105 = claude CLI 세션
  return procs.concat(extra);
}
test('sessionOpenMcpStartupIsNotACommand', () => {
  const st = L.createState(claudeLogs());
  let r;
  for (let t = 1000; t < 1200; t++) {
    const k = t - 1000, busy = Math.min(k, 30) * 0.3;            // 처음 30초 동안 30%
    r = (L.ingest(st, { procs: withSession(k, [
      { pid: 700, ppid: 100, name: 'npm exec @playwright/mcp@latest', cpuSec: busy, mem: 1e7 },
      { pid: 701, ppid: 100, name: 'node', cpuSec: busy, mem: 1e7 },
      { pid: 702, ppid: 100, name: 'Python', cpuSec: busy, mem: 1e7 },
    ]), userIdleSec: 9999, aiLogs: { claude: [{ t: 900, type: 'system', sub: 'stop_hook_summary' }] } }, t), L.step(st, t));
    assert.notEqual(st.t.claude.status, 'cmd', `t=${t}`);
  }
  assert.equal(r.hold, false);
});

test('aiShellCommandStillCountsForLogTargets', () => {
  // AI 가 셸로 띄운 긴 빌드: 기록상 도구 실행 30분이 지나도, 명령이 CPU 를 쓰면 "명령 실행 중"
  const st = L.createState(claudeLogs());
  let c = 0, r;
  for (let t = 1000; t < 1015; t++) {
    c += 0.5;
    r = (L.ingest(st, { procs: withSession(t - 1000, [
      { pid: 800, ppid: 100, name: 'zsh', cpuSec: 0, mem: 1e6 },
      { pid: 801, ppid: 800, name: 'cargo', cpuSec: c, mem: 1e7 },
    ]), userIdleSec: 9999, aiLogs: { claude: [{ t: 1000 - 3600, type: 'assistant', stop: 'tool_use', tool: true }] } }, t), L.step(st, t));
  }
  assert.equal(st.t.claude.status, 'cmd');
  assert.equal(r.hold, true);
});

test('appTerminalCommandIsNotAiForLogTargets', () => {
  // Claude 앱 안 터미널(Claude Helper → zsh)에서 사람이 돌린 명령은 AI 작업이 아님
  const st = L.createState(claudeLogs());
  let c = 0;
  for (let t = 1000; t < 1015; t++) {
    c += 0.5;
    L.ingest(st, { procs: withSession(t - 1000, [
      { pid: 900, ppid: 201, name: 'zsh', cpuSec: 0, mem: 1e6 },
      { pid: 901, ppid: 900, name: 'python3', cpuSec: c, mem: 1e7 },
    ]), userIdleSec: 9999, aiLogs: { claude: [] } }, t);
    L.step(st, t);
  }
  assert.equal(st.t.claude.status, 'idle');
});

// ---------------------------------------------------------------- 사람이 쓰는 중이면 자동 동작 안 함 (2026-11-28)
test('userBusyDelaysEvenIfOldToggleOff', () => {
  const st = L.createState(base({ userIdle: false }));   // 예전 설정 파일에 꺼 둔 값이 있어도 항상 지킴
  run(st, 1000, 5, 0.5);
  let fired = null;
  for (let t = 1005; t < 1005 + 900; t++) {
    L.ingest(st, smp(st._cpu, [], 3), t);
    const r = L.step(st, t);
    if (r.fire || r.alert) fired = t;
  }
  assert.equal(fired, null);
});

test('autoPendingCancelsOnInputThenRecounts', () => {
  const st = L.createState(base({ graceSec: 30, idleMin: 1 }));
  run(st, 1000, 5, 0.5);
  let t = 1005, u = 0, alertAt = null;
  for (; t < 1300 && !alertAt; t++) { L.ingest(st, smp(st._cpu, [], 9999), t); if (L.step(st, t).alert) alertAt = t; }
  assert.ok(alertAt);
  // 예고 5초째에 마우스를 움직임 → 취소되고 실행되지 않음
  let fired = null, cancelled = null;
  for (let i = 1; i <= 40; i++, t++) {
    u = i >= 5 ? i - 5 : 9999;
    L.ingest(st, smp(st._cpu, [], u), t);
    const r = L.step(st, t);
    if (r.fire) fired = r.fire;
    if (r.cancelled) cancelled = r.cancelled;
  }
  assert.equal(fired, null);
  assert.equal(cancelled, 'auto');
  // 손을 뗀 채로 1분(+예고 30초)이 지나면 다시 실행
  for (let i = 0; i < 120 && !fired; i++, t++) {
    u++;
    L.ingest(st, smp(st._cpu, [], u), t);
    const r = L.step(st, t);
    if (r.fire) fired = r.fire;
  }
  assert.equal(fired, 'sleep');
});

test('manualPendingIsNotCancelledByInput', () => {
  const st = L.createState(base());
  L.ingest(st, smp(0, [], 0), 1000);
  L.startPending(st, 'sleep', 5, 1000);
  let fired = null;
  for (let t = 1001; t <= 1006; t++) { L.ingest(st, smp(0, [], 0), t); const r = L.step(st, t); if (r.fire) fired = r.fire; }
  assert.equal(fired, 'sleep');
});

// ---------------------------------------------------------------- 윈도우에서 옮겨 온 규칙
const noAi = (userIdleSec, cpuPct = 5, netBytes = 0) => ({ procs: [], userIdleSec, netBytes, memTotal: 16e9, memUsed: 8e9, cpuPct });

test('awayFiresWhenNobodyUsesMac', () => {
  const st = L.createState(base({ auto: false, away: true, awayMin: 30, awayAction: 2 }));
  let alert = null, fired = null;
  for (let t = 0; t <= 1800 + 40; t += 1) {
    L.ingest(st, noAi(t), 5000 + t);
    const r = L.step(st, 5000 + t);
    if (r.alert && alert == null) { alert = t; assert.equal(r.push.reason, 'away'); }
    if (r.fire) fired = r.fire;
  }
  assert.equal(alert, 1800);
  assert.equal(fired, 'sleep');
});

test('awayWaitsWhileBusyCpu', () => {
  const st = L.createState(base({ auto: false, away: true, awayMin: 30 }));
  let alert = false;
  for (let t = 0; t <= 2400; t++) { L.ingest(st, noAi(t, 60), 5000 + t); if (L.step(st, 5000 + t).alert) alert = true; }
  assert.equal(alert, false);
  assert.equal(st.awayBusy, 'cpu');
});

test('quietHoursBlockAutoAndAway', () => {
  const d = new Date(2026, 10, 28, 12, 0, 0).getTime() / 1000;      // 낮 12시
  const st = L.createState(base({ auto: false, away: true, awayMin: 5, quiet: true, quietFrom: 540, quietTo: 1080 }));
  let alert = false;
  for (let t = 0; t <= 600; t++) { L.ingest(st, noAi(t), d + t); if (L.step(st, d + t).alert) alert = true; }
  assert.equal(alert, false);
  assert.equal(st.quietNow, true);
  // 밤 사이를 넘는 구간 (22:00~07:00)
  assert.equal(L.quietTime({ quiet: true, quietFrom: 1320, quietTo: 420 }, new Date(2026, 10, 28, 23, 30).getTime() / 1000), true);
  assert.equal(L.quietTime({ quiet: true, quietFrom: 1320, quietTo: 420 }, new Date(2026, 10, 28, 8, 0).getTime() / 1000), false);
});

test('deadlineWaitsForUserThenFiresOnce', () => {
  const at = new Date(2026, 10, 28, 2, 0, 0).getTime() / 1000;        // 02:00
  const st = L.createState(base({ auto: false, deadline: true, deadlineMin: 120, deadlineAction: 3 }));
  let alerts = 0, fired = null, t = at - 10;
  for (; t < at + 60; t++) { L.ingest(st, noAi(1), t); if (L.step(st, t).alert) alerts++; }   // 아직 쓰는 중
  assert.equal(alerts, 0);
  assert.equal(st.deadlineUser, true);
  let u = 0;
  for (; t < at + 600; t++) {
    L.ingest(st, noAi(u++), t);
    const r = L.step(st, t);
    if (r.alert) { alerts++; assert.equal(st.pending.total, 60); }
    if (r.fire) fired = r.fire;
  }
  assert.equal(alerts, 1);
  assert.equal(fired, 'shutdown');
});

test('deadlineWaitsForAi', () => {
  const at = new Date(2026, 10, 28, 2, 0, 0).getTime() / 1000;
  const st = L.createState(base({ auto: false, deadline: true, deadlineMin: 120, deadlineWait: true }));
  let cpu = 0, alert = false;
  for (let t = at - 20; t < at + 300; t++) { cpu += 0.5; L.ingest(st, smp(cpu, [], 9999), t); if (L.step(st, t).alert) alert = true; }
  assert.equal(alert, false);
  assert.equal(st.deadlineWaiting, true);
});

test('downloadHoldsAwakeAndDelaysAuto', () => {
  const st = L.createState(base({ net: true, netTh: 1, graceSec: 30, idleMin: 1 }));
  run(st, 1000, 5, 0.5);
  let bytes = 0, alert = false, hold = false;
  for (let t = 1005; t < 1300; t++) {
    bytes += 5 * 1048576;                       // 5 MB/s 내려받는 중
    const s = smp(st._cpu, [], 9999); s.netBytes = bytes;
    L.ingest(st, s, t);
    const r = L.step(st, t);
    if (r.alert) alert = true;
    hold = r.hold;
  }
  assert.equal(alert, false);
  assert.equal(hold, true);
  assert.equal(st.netBusy, true);
});

test('lockWhenAwayWhileHolding', () => {
  const st = L.createState(base({ lock: true, lockMin: 5, lockScreen: true }));
  L.setForce(st, 60, 1000);
  let locks = 0;
  for (let t = 0; t <= 700; t++) { L.ingest(st, noAi(t), 1000 + t); const r = L.step(st, 1000 + t); if (r.lock) { locks++; assert.equal(r.lockScreen, true); } }
  assert.equal(locks, 1);
});

// ---------------------------------------------------------------- 2026-12-23 시뮬레이션에서 나온 문제
const logTarget = (id, key) => ({ id, label: id, names: id, mode: 'cpu', logs: key, enabled: true });
// f(초) → {logs, idle, cpu, net, media}. 1초마다 측정하고 일어난 일을 돌려줌
function simulate(st, key, start, sec, f) {
  const out = { alert: null, fire: null, cancelled: null, why: null }; let bytes = 0;
  for (let t = 0; t <= sec && !out.fire; t++) {
    const x = f(t, st); bytes += (x.net || 0) * 1048576;
    L.ingest(st, { procs: [{ pid: 10, ppid: 1, name: key, cpuSec: 0, mem: 1 }], userIdleSec: x.idle ?? t, cpuPct: x.cpu ?? 5,
      netBytes: bytes, media: !!x.media, aiLogs: { [key]: (x.logs || []).map(e => ({ ...e, t: start + e.t })) } }, start + t);
    const r = L.step(st, start + t);
    if (r.alert && out.alert == null) { out.alert = t; out.why = st.pending.why; }
    if (r.cancelled) out.cancelled = t;
    if (r.fire) out.fire = t;
  }
  return out;
}
const toolAt = t => ({ t, type: 'assistant', stop: 'tool_use', tool: true });
const doneAt = t => ({ t, type: 'system', sub: 'turn_duration' });
const claudeOnly = over => L.createState(base({ targets: [logTarget('claude', 'claude')], ...over }));

test('pendingCancelsWhenAiStartsAgain', () => {
  for (const [over, why] of [[{ idleMin: 1 }, 'auto'], [{ auto: false, away: true, awayMin: 5 }, 'away']]) {
    const st = claudeOnly(over); let again = null;
    const r = simulate(st, 'claude', 1e6, 1500, (t, s) => {
      if (s.pending && again == null) again = t;
      return { logs: [t < 100 || again != null ? toolAt(t) : doneAt(100)] };
    });
    assert.equal(r.why, why);
    assert.ok(r.cancelled != null && r.cancelled <= r.alert + 2);
    assert.equal(r.fire, null);
  }
});

test('codexToolCallCountsAsLongAsClaude', () => {
  const at = 1e6, call = { t: at, type: 'response_item', sub: 'function_call', tool: true };
  assert.equal(L.logWorking([call], at + 720).working, true);
  assert.equal(L.logWorking([call], at + 31 * 60).working, false);
});

test('awayCountsFromTheEndOfAiWork', () => {
  const st = claudeOnly({ auto: false, away: true, awayMin: 30 });
  const r = simulate(st, 'claude', 1e6, 7200 + 2000, t => ({ logs: [t < 7200 ? toolAt(t) : doneAt(7200)] }));
  assert.ok(r.alert >= 7200 + 1800 - 1 && r.alert <= 7200 + 1805, String(r.alert));
});

test('awayCountsFromTheEndOfForceAwakeAndDownload', () => {
  const st = claudeOnly({ auto: false, away: true, awayMin: 30 });
  L.setForce(st, 60, 1e6);
  const r = simulate(st, 'claude', 1e6, 6000, () => ({}));
  assert.ok(r.alert >= 5400 && r.alert <= 5405, String(r.alert));
  const st2 = claudeOnly({ auto: false, away: true, awayMin: 30, net: true, netTh: 0.5 });
  const r2 = simulate(st2, 'claude', 1e6, 6000, t => ({ net: t < 3000 ? 0.8 : 0 }));
  assert.ok(r2.alert >= 4795 && r2.alert <= 4805, String(r2.alert));
});

test('videoOrCallCountsAsUsing', () => {
  const st = claudeOnly({ auto: true, idleMin: 5, away: true, awayMin: 30 });
  const r = simulate(st, 'claude', 1e6, 9000, t => ({ media: t < 7200, logs: [t < 60 ? toolAt(t) : doneAt(60)] }));
  assert.ok(r.alert >= 7200 + 299, String(r.alert));
});

test('shortCpuDipDoesNotSleep', () => {
  const st = claudeOnly({ auto: false, away: true, awayMin: 30 });
  const r = simulate(st, 'claude', 1e6, 4500, t => ({ cpu: t >= 2400 && t < 2430 || t >= 3600 ? 10 : 90 }));
  assert.ok(r.alert >= 3600 + 179 && r.alert <= 3600 + 185, String(r.alert));
});

test('deadlineSkippedIfStartedOrWokenAfterIt', () => {
  const day = new Date(2026, 11, 24, 0, 0, 0).getTime() / 1000, over = { auto: false, deadline: true, deadlineMin: 120 };
  assert.equal(simulate(claudeOnly(over), 'claude', day + 5 * 3600, 1200, () => ({})).alert, null);   // 05:00 에 켬
  const st = claudeOnly(over);
  simulate(st, 'claude', day + 3600, 60, () => ({}));                                                  // 01:00 에 켜져 있다가 잠듦
  assert.equal(simulate(st, 'claude', day + 5 * 3600, 1200, () => ({})).alert, null);                  // 05:00 에 깨어남
  assert.equal(simulate(claudeOnly(over), 'claude', day + 7000, 1200, () => ({})).why, 'deadline');    // 02:00 에 켜져 있었음
});
