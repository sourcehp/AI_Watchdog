// 휴대폰 알림: 텔레그램 봇 또는 ntfy. 텔레그램 봇 토큰은 macOS 키체인에 저장 (설정 파일에는 안 씀).
// 윈도우판(AIWatchdog.ps1 의 Send-Push / Find-TelegramChat)과 같은 동작.
import Foundation
import Security

final class Push {
    private static let service = "com.nik.aiwatchdog.telegram"
    private let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 10
        c.timeoutIntervalForResource = 20
        return URLSession(configuration: c)
    }()

    // ---------------------------------------------------------------- 키체인
    static func token() -> String? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
                                kSecAttrAccount as String: "bot", kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var out: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data,
              let s = String(data: d, encoding: .utf8), !s.isEmpty else { return nil }
        return s
    }

    static func setToken(_ token: String) {
        let base: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: "bot"]
        SecItemDelete(base as CFDictionary)
        guard !token.isEmpty, let d = token.data(using: .utf8) else { return }
        var add = base; add[kSecValueData as String] = d
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(add as CFDictionary, nil)
    }

    // ---------------------------------------------------------------- 보내기
    /// m: {provider, title, body, topic, server, chat}. done 은 메인 스레드에서 {ok, code, text, provider} 로 불림
    func send(_ m: [String: Any], done: @escaping ([String: Any]) -> Void) {
        let provider = m["provider"] as? String ?? "telegram"
        let title = m["title"] as? String ?? "AI Watchdog", body = m["body"] as? String ?? ""
        let url: URL?, payload: [String: Any]
        if provider == "telegram" {
            let chat = (m["chat"] as? String ?? "").filter { !$0.isWhitespace }
            guard let tok = Self.token() else { return finish(["ok": false, "need": "token", "provider": provider], done) }
            guard !chat.isEmpty else { return finish(["ok": false, "code": 400, "text": "chat not found", "provider": provider], done) }
            url = URL(string: "https://api.telegram.org/bot\(tok)/sendMessage")
            payload = ["chat_id": chat, "text": title + "\n" + body, "disable_web_page_preview": true]
        } else {
            let topic = (m["topic"] as? String ?? "").trimmingCharacters(in: .whitespaces)
            var server = (m["server"] as? String ?? "").trimmingCharacters(in: .whitespaces)
            while server.hasSuffix("/") { server.removeLast() }
            if server.isEmpty { server = "https://ntfy.sh" }
            guard !topic.isEmpty else { return finish(["ok": false, "code": 400, "text": "topic", "provider": provider], done) }
            url = URL(string: server)
            payload = ["topic": topic, "title": title, "message": body]
        }
        guard let u = url, let data = try? JSONSerialization.data(withJSONObject: payload) else {
            return finish(["ok": false, "code": 0, "text": "bad url", "provider": provider], done)
        }
        request(u, body: data) { res in var out = res; out["provider"] = provider; self.finish(out, done) }
    }

    /// 봇이 받은 최근 메시지에서 채팅 ID 를 찾음 → {ok, chat, who} 또는 {ok:false, ...}
    func findChat(done: @escaping ([String: Any]) -> Void) {
        guard let tok = Self.token() else { return finish(["ok": false, "need": "token", "provider": "telegram"], done) }
        guard let u = URL(string: "https://api.telegram.org/bot\(tok)/getUpdates") else { return }
        request(u, body: nil) { r in
            if r["code"] as? Int == 409, let del = URL(string: "https://api.telegram.org/bot\(tok)/deleteWebhook") {
                // 웹훅이 걸려 있으면 getUpdates 가 막힘: 풀고 다시 시도
                self.request(del, body: nil) { _ in self.request(u, body: nil) { r2 in self.finish(Self.chatFrom(r2), done) } }
                return
            }
            self.finish(Self.chatFrom(r), done)
        }
    }

    private static func chatFrom(_ r: [String: Any]) -> [String: Any] {
        guard r["ok"] as? Bool == true, let d = r["body"] as? Data,
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else {
            var e = r; e["body"] = nil; e["provider"] = "telegram"; return e
        }
        var chat: [String: Any]?
        for upd in o["result"] as? [[String: Any]] ?? [] {
            for k in ["message", "edited_message", "channel_post", "my_chat_member"] {
                if let c = (upd[k] as? [String: Any])?["chat"] as? [String: Any] { chat = c }
            }
        }
        guard let c = chat, let id = c["id"] else { return ["ok": false, "noMessage": true, "provider": "telegram"] }
        let who = ["first_name", "last_name", "title", "username"].compactMap { c[$0] as? String }.first ?? "\(id)"
        return ["ok": true, "chat": "\(id)", "who": who, "provider": "telegram"]
    }

    private func request(_ url: URL, body: Data?, done: @escaping ([String: Any]) -> Void) {
        var req = URLRequest(url: url)
        if let b = body {
            req.httpMethod = "POST"; req.httpBody = b
            req.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        }
        session.dataTask(with: req) { data, resp, err in
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            var text = err?.localizedDescription ?? ""
            if let d = data, let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let desc = o["description"] as? String { text = desc }
            done(["ok": err == nil && (200..<300).contains(code), "code": code, "text": text, "body": data ?? Data()])
        }.resume()
    }

    private func finish(_ r: [String: Any], _ done: @escaping ([String: Any]) -> Void) {
        var r = r; r["body"] = nil
        DispatchQueue.main.async { done(r) }
    }
}
