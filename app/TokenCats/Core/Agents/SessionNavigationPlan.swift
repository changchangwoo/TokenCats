import Foundation

enum SessionJumpProblem: Equatable, Sendable {
    case missingTarget
    case unsupportedTerminal
    case cmuxExternalAccess
    case missingApplication
    case targetGone
    case permissionDenied
    case failed
}

enum SessionJumpCapability: Equatable, Sendable {
    case exact
    case needsSetup(SessionJumpProblem)
    case unavailable(SessionJumpProblem)
}

enum SessionJumpResult: Equatable, Sendable {
    case succeeded
    case failed(SessionJumpProblem)
}

enum SessionJumpAction: Equatable, Sendable {
    case command(String, [String])
    case openURL(String)
    case selectTerminalTTY(String)
    case selectTmuxPane(socket: String, pane: String)
}

/// A plan, not an action: window activation and external commands only happen after a click.
struct SessionNavigationPlan: Equatable, Sendable {
    let capability: SessionJumpCapability
    let actions: [SessionJumpAction]

    static func make(target: SessionJumpTarget?, cmuxReachable: Bool = false) -> Self {
        guard let target else { return Self(capability: .unavailable(.missingTarget), actions: []) }
        let host: SessionJumpAction
        switch target.host {
        case .orca(let handle):
            host = .command("orca", ["terminal", "switch", "--terminal", handle, "--json"])
        case .cmux(let workspace, let surface):
            guard cmuxReachable else { return Self(capability: .needsSetup(.cmuxExternalAccess), actions: []) }
            var actions = tmuxActions(for: target.tmux)
            actions += [
                .command("cmux", ["select-workspace", "--workspace", workspace]),
                .command("cmux", ["focus-panel", "--panel", surface]),
            ]
            return Self(capability: .exact, actions: actions)
        case .terminal(let tty):
            host = .selectTerminalTTY(tty.hasPrefix("/dev/") ? tty : "/dev/\(tty)")
        case .iterm2(let id):
            let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
            guard let encoded = id.addingPercentEncoding(withAllowedCharacters: allowed) else {
                return Self(capability: .unavailable(.missingTarget), actions: [])
            }
            host = .openURL("iterm2:reveal?sessionid=\(encoded)")
        case .wezterm(let pane):
            host = .command("wezterm", ["cli", "activate-pane", "--pane-id", pane])
        case .unsupported:
            return Self(capability: .unavailable(.unsupportedTerminal), actions: [])
        }
        return Self(capability: .exact, actions: tmuxActions(for: target.tmux) + [host])
    }

    private static func tmuxActions(for tmux: SessionJumpTarget.Tmux?) -> [SessionJumpAction] {
        guard let tmux else { return [] }
        return [.selectTmuxPane(socket: tmux.socket, pane: tmux.pane)]
    }
}
