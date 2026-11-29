import AppKit
import Foundation

/// Executes a previously captured, exact terminal address. UI never guesses from a folder name.
enum SessionJumper {
    private static let orcaCLICandidates = ["/usr/local/bin/orca", "/opt/homebrew/bin/orca"]

    static func capability(for target: SessionJumpTarget?) async -> SessionJumpCapability {
        guard let target else { return .unavailable(.missingTarget) }
        if case .cmux = target.host {
            guard !NSRunningApplication.runningApplications(withBundleIdentifier: "com.cmuxterm.app").isEmpty else {
                return .unavailable(.targetGone)
            }
            let reachable = await Task.detached { cmuxExecutable().map {
                SystemCommandRunner().run($0, ["ping", "--json"]).status == 0
            } ?? false }.value
            return SessionNavigationPlan.make(target: target, cmuxReachable: reachable).capability
        }
        return SessionNavigationPlan.make(target: target).capability
    }

    static func jump(to target: SessionJumpTarget?) async -> SessionJumpResult {
        guard let target else { return .failed(.missingTarget) }
        if case .iterm2(let id) = target.host, let problem = await verifyITermSession(id) { return .failed(problem) }
        let capability = await capability(for: target)
        guard capability == .exact else {
            switch capability {
            case .needsSetup(let problem), .unavailable(let problem): return .failed(problem)
            case .exact: break
            }
            return .failed(.failed)
        }
        let plan = SessionNavigationPlan.make(target: target, cmuxReachable: true)
        for action in plan.actions {
            let failure = await perform(action)
            if let failure { return .failed(failure) }
        }
        switch target.host {
        case .orca: NSRunningApplication.runningApplications(withBundleIdentifier: "com.stablyai.orca").first?.activate()
        case .cmux: NSRunningApplication.runningApplications(withBundleIdentifier: "com.cmuxterm.app").first?.activate()
        case .wezterm: NSRunningApplication.runningApplications(withBundleIdentifier: "com.github.wez.wezterm").first?.activate()
        default: break
        }
        return .succeeded
    }

    private static func verifyITermSession(_ id: String) async -> SessionJumpProblem? {
        guard NSRunningApplication.runningApplications(withBundleIdentifier: "com.googlecode.iterm2").isEmpty == false else {
            return .targetGone
        }
        let guid = String(id.split(separator: ":").last ?? Substring(id))
        return await Task.detached {
            let script = "tell application \"iTerm2\"\nrepeat with w in windows\nrepeat with t in tabs of w\nrepeat with s in sessions of t\nif unique ID of s is \(Self.appleScriptString(guid)) then return \"found\"\nend repeat\nend repeat\nend repeat\nend tell\nreturn \"missing\""
            let result = SystemCommandRunner().run("/usr/bin/osascript", ["-e", script])
            if result.status != 0 { return .permissionDenied }
            return result.stdout.contains("found") ? nil : .targetGone
        }.value
    }

    private static func perform(_ action: SessionJumpAction) async -> SessionJumpProblem? {
        switch action {
        case .openURL(let string):
            guard let url = URL(string: string), NSWorkspace.shared.open(url) else { return .missingApplication }
            return nil
        case .selectTerminalTTY(let tty):
            return await Task.detached {
                // AppleScript selects only a tab whose actual tty matches the captured value.
                let script = "tell application \"Terminal\" to repeat with w in windows\nrepeat with t in tabs of w\nif tty of t is \(Self.appleScriptString(tty)) then\nset selected tab of w to t\nset frontmost of w to true\nactivate\nreturn \"selected\"\nend if\nend repeat\nend repeat\nreturn \"missing\""
                let result = SystemCommandRunner().run("/usr/bin/osascript", ["-e", script])
                if result.status != 0 { return .permissionDenied }
                return result.stdout.contains("selected") ? nil : .targetGone
            }.value
        case .selectTmuxPane(let socket, let pane):
            return await Task.detached {
                guard let executable = ["/opt/homebrew/bin/tmux", "/usr/local/bin/tmux"]
                    .first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else { return .missingApplication }
                let runner = SystemCommandRunner()
                let address = runner.run(executable, ["-S", socket, "display-message", "-p", "-t", pane,
                                                      "#{session_id}:#{window_id}"])
                guard address.status == 0 else { return .targetGone }
                let window = address.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
                guard window.range(of: #"^\$[0-9]+:@[0-9]+$"#, options: .regularExpression) != nil else {
                    return .targetGone
                }
                guard runner.run(executable, ["-S", socket, "select-window", "-t", window]).status == 0,
                      runner.run(executable, ["-S", socket, "select-pane", "-t", pane]).status == 0 else {
                    return .targetGone
                }
                return nil
            }.value
        case .command(let name, let arguments):
            return await Task.detached {
                let executable: String?
                switch name {
                case "orca": executable = orcaCLICandidates.first(where: { FileManager.default.isExecutableFile(atPath: $0) })
                case "cmux": executable = cmuxExecutable()
                case "wezterm": executable = ["/opt/homebrew/bin/wezterm", "/usr/local/bin/wezterm", "/Applications/WezTerm.app/Contents/MacOS/wezterm"].first(where: { FileManager.default.isExecutableFile(atPath: $0) })
                default: executable = nil
                }
                guard let executable else { return .missingApplication }
                let result = SystemCommandRunner().run(executable, arguments)
                if result.status != 0 { return .targetGone }
                if name == "orca" {
                    guard let data = result.stdout.data(using: .utf8),
                          let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                          object["ok"] as? Bool == true else { return .targetGone }
                }
                return nil
            }.value
        }
    }

    private static func cmuxExecutable() -> String? {
        ["/opt/homebrew/bin/cmux", "/usr/local/bin/cmux", "/Applications/cmux.app/Contents/Resources/bin/cmux"]
            .first(where: { FileManager.default.isExecutableFile(atPath: $0) })
    }

    private static func appleScriptString(_ value: String) -> String {
        "\"" + value.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }
}
