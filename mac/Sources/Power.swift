// 깨워 두기(caffeinate), 화면 끄기·절전·종료, 로그인 항목, 알림
import AppKit
import IOKit.pwr_mgt
import ServiceManagement
import UserNotifications

final class Power {
    private var caffeinate: Process?
    private var keepDisplay = false

    /// on=true 이면 맥을 깨워 둠. AI Watchdog가 죽으면 caffeinate 도 같이 끝남(-w).
    func hold(_ on: Bool, display: Bool) {
        if !on { release(); return }
        if let p = caffeinate, p.isRunning, keepDisplay == display { return }
        release()
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/caffeinate")
        p.arguments = (display ? ["-d", "-i"] : ["-i"]) + ["-w", String(getpid())]
        do { try p.run(); caffeinate = p; keepDisplay = display } catch { caffeinate = nil }
    }

    func release() {
        if let p = caffeinate, p.isRunning { p.terminate() }
        caffeinate = nil
    }

    /// 다른 앱이 화면을 켜 두라고 했는지 (영상 재생, 화상회의 등). 우리가 띄운 caffeinate 는 뺌
    func othersKeepDisplayOn() -> Bool {
        var raw: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsByProcess(&raw) == kIOReturnSuccess,
              let all = raw?.takeRetainedValue() as? [NSNumber: [[String: Any]]] else { return false }
        let mine: Set<Int32> = [getpid(), caffeinate?.processIdentifier ?? 0]
        for (pid, list) in all where !mine.contains(pid.int32Value) {
            for a in list {
                let type = a[kIOPMAssertionTypeKey] as? String ?? ""
                let on = (a[kIOPMAssertionLevelKey] as? NSNumber)?.intValue ?? 0
                if on != 0, type == "PreventUserIdleDisplaySleep" || type == "NoDisplaySleepAssertion" { return true }
            }
        }
        return false
    }

    func screenOff() {
        // 마우스를 막 누른 직후라 바로 다시 켜지지 않게 잠깐 기다림
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { Self.run("/usr/bin/pmset", ["displaysleepnow"]) }
    }

    /// 화면 잠금 (macOS 의 "화면 잠금" 메뉴와 같은 동작). 잠근 뒤 화면도 끌 수 있음.
    func lockScreen(thenScreenOff: Bool) {
        typealias Fn = @convention(c) () -> Int32
        if let h = dlopen("/System/Library/PrivateFrameworks/login.framework/Versions/Current/login", RTLD_LAZY),
           let sym = dlsym(h, "SACLockScreenImmediate") {
            _ = unsafeBitCast(sym, to: Fn.self)()
            if thenScreenOff { screenOff() }
        } else {
            // 잠금 함수를 못 찾으면 화면을 끔 (잠자기 후 암호 요구 설정이면 잠김)
            screenOff()
        }
    }

    func sleepNow() {
        release()
        Self.run("/usr/bin/pmset", ["sleepnow"])
    }

    /// 실패하면 이유를 돌려줌 (처음엔 "System Events 제어" 허용 창이 뜸)
    func shutdown() -> String? {
        release()
        var err: NSDictionary?
        NSAppleScript(source: "tell application \"System Events\" to shut down")?.executeAndReturnError(&err)
        guard let e = err else { return nil }
        return (e[NSAppleScript.errorMessage] as? String) ?? "shutdown failed"
    }

    private static func run(_ path: String, _ args: [String]) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args
        try? p.run()
    }

    // ---------------------------------------------------------------- 로그인할 때 실행
    static var startupEnabled: Bool { SMAppService.mainApp.status == .enabled }

    static func setStartup(_ on: Bool) -> String? {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    // ---------------------------------------------------------------- 알림
    static func notify(title: String, body: String) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return fallbackNotify(title: title, body: body) }
            let c = UNMutableNotificationContent()
            c.title = title
            c.body = body
            center.add(UNNotificationRequest(identifier: UUID().uuidString, content: c, trigger: nil)) { error in
                if error != nil { fallbackNotify(title: title, body: body) }
            }
        }
    }

    private static func fallbackNotify(title: String, body: String) {
        let esc = { (s: String) in s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") }
        run("/usr/bin/osascript", ["-e", "display notification \"\(esc(body))\" with title \"\(esc(title))\""])
    }
}
