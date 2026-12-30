import Foundation

/// `claude-limits.json`, written by the status-line wrapper from Claude Code's `rate_limits`.
/// `{"updated_at": epoch, "five_hour"?: {"used_percentage", "resets_at"}, "seven_day"?: {...}}`
/// The file keeps a window Claude Code stopped reporting, so one that ended a full window length before the
/// latest report is left out.
enum ClaudeLimitSnapshot {
    static func reading(from data: Data) -> LimitReading? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let updated = number(object["updated_at"]) else { return nil }
        let windows = [("five_hour", LimitWindowKind.fiveHour, 5 * 3_600.0), ("seven_day", .weekly, 7 * 86_400.0)]
            .compactMap { key, kind, length -> LimitWindow? in
                guard let window = object[key] as? [String: Any],
                      let used = number(window["used_percentage"]), let resets = number(window["resets_at"]),
                      // Reports kept arriving for a whole window after this one ended and none brought its
                      // successor: Claude Code is not reporting this limit.
                      updated - resets < length
                else { return nil }
                return LimitWindow(kind: kind, usedPercent: used, resetsAt: Date(timeIntervalSince1970: resets))
            }
        return LimitReading(provider: .claude, windows: windows, observedAt: Date(timeIntervalSince1970: updated))
    }

    static func read(url: URL) -> LimitReading? {
        (try? Data(contentsOf: url)).flatMap(reading)
    }

    private static func number(_ value: Any?) -> Double? { (value as? NSNumber)?.doubleValue }
}
