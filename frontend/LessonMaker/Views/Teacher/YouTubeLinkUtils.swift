import Foundation

enum YouTubeLinkUtils {
    struct Segment: Equatable {
        var start: Int?
        var end: Int?
        var isEmpty: Bool { start == nil && end == nil }
    }

    // ⚠️ Ye 4 naam Android (YouTubeLinkUtils.kt) ke naamon se BILKUL same hone chahiye
    private static let kStart1 = "start", kEnd1 = "end", kStart2 = "start2", kEnd2 = "end2"

    private static func normalized(_ raw: String) -> String {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.contains("://") ? t : "https://" + t
    }

    static func isYouTube(_ url: String) -> Bool {
        guard let host = URLComponents(string: normalized(url))?.host?.lowercased() else { return false }
        return host.hasSuffix("youtube.com") || host == "youtu.be"
    }

    static func videoId(_ url: String) -> String? {
        guard let c = URLComponents(string: normalized(url)), let host = c.host?.lowercased() else { return nil }
        var id: String?
        if host == "youtu.be" {
            id = c.path.split(separator: "/").first.map(String.init)
        } else if host.hasSuffix("youtube.com") {
            if let v = c.queryItems?.first(where: { $0.name == "v" })?.value { id = v }
            else {
                let p = c.path.split(separator: "/").map(String.init)
                if p.count >= 2, ["embed", "shorts", "live", "v"].contains(p[0]) { id = p[1] }
            }
        }
        // sirf valid 11-char id (JS mein inject hoti hai, isliye sanitize)
        guard let id, id.range(of: "^[A-Za-z0-9_-]{11}$", options: .regularExpression) != nil else { return nil }
        return id
    }

    /// "2:00", "1:02:30", "90" -> seconds.  Khali/ghalat -> nil
    static func parseTime(_ s: String) -> Int? {
        let t = s.trimmingCharacters(in: .whitespaces)
        if t.isEmpty { return nil }
        let parts = t.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count <= 3 else { return nil }
        var total = 0
        for (i, p) in parts.enumerated() {
            guard let n = Int(p), n >= 0, (i == 0 || n < 60) else { return nil }
            total = total * 60 + n
        }
        return total
    }

    static func formatTime(_ sec: Int?) -> String {
        guard let s = sec else { return "" }
        let h = s / 3600, m = (s % 3600) / 60, ss = s % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, ss) : String(format: "%d:%02d", m, ss)
    }

    private static func read(_ url: String, _ a: String, _ b: String) -> (Int?, Int?) {
        let items = URLComponents(string: normalized(url))?.queryItems ?? []
        func v(_ n: String) -> Int? { items.first { $0.name == n }?.value.flatMap { Int($0) } }
        return (v(a), v(b))
    }
    static func readTimes(_ url: String) -> (Int?, Int?)  { read(url, kStart1, kEnd1) }
    static func readTimes2(_ url: String) -> (Int?, Int?) { read(url, kStart2, kEnd2) }

    static func buildUrl(_ raw: String, _ a: Int?, _ b: Int?, _ c: Int? = nil, _ d: Int? = nil) -> String {
        guard var comp = URLComponents(string: normalized(raw)) else { return raw }
        let mine = [kStart1, kEnd1, kStart2, kEnd2]
        var items = (comp.queryItems ?? []).filter { !mine.contains($0.name) }
        if let a { items.append(.init(name: kStart1, value: String(a))) }
        if let b { items.append(.init(name: kEnd1,   value: String(b))) }
        if let c { items.append(.init(name: kStart2, value: String(c))) }
        if let d { items.append(.init(name: kEnd2,   value: String(d))) }
        comp.queryItems = items.isEmpty ? nil : items
        return comp.string ?? raw
    }

    /// URL se parts nikalta hai (student side par player ke liye)
    static func segments(from url: String) -> [Segment] {
        let (a, b) = readTimes(url), (c, d) = readTimes2(url)
        return [Segment(start: a, end: b), Segment(start: c, end: d)].filter { !$0.isEmpty }
    }
}
