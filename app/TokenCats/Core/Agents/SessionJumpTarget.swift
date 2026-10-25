import Foundation

/// Stable terminal identity captured when an agent hook fires. It carries no credentials or transcript content.
struct SessionJumpTarget: Codable, Equatable, Sendable {
    enum Host: Codable, Equatable, Sendable {
        case orca(String)
        case cmux(workspace: String, surface: String)
        case terminal(String)
        case iterm2(String)
        case wezterm(String)
        case unsupported
    }

    struct Tmux: Codable, Equatable, Sendable {
        let socket: String
        let pane: String
    }

    let host: Host
    let tmux: Tmux?

    private enum CodingKeys: String, CodingKey { case host, tmux }

    /// A newer or removed terminal adapter must not make the entire saved session unreadable.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        host = (try? container.decode(Host.self, forKey: .host)) ?? .unsupported
        tmux = try container.decodeIfPresent(Tmux.self, forKey: .tmux)
    }

    init(host: Host, tmux: Tmux?) {
        self.host = host
        self.tmux = tmux
    }

    static func detect(environment: [String: String], tty: String?) -> Self? {
        func value(_ key: String) -> String? {
            guard let raw = environment[key]?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !raw.isEmpty, raw.utf8.count <= 256, !raw.contains("\n"), !raw.contains("\0") else { return nil }
            return raw
        }

        let host: Host
        if let id = value("ORCA_TERMINAL_HANDLE") {
            host = .orca(id)
        } else if let workspace = value("CMUX_WORKSPACE_ID"), let surface = value("CMUX_SURFACE_ID") {
            host = .cmux(workspace: workspace, surface: surface)
        } else if let id = value("ITERM_SESSION_ID") {
            host = .iterm2(id)
        } else if let id = value("WEZTERM_PANE") {
            host = .wezterm(id)
        } else if value("TERM_PROGRAM") == "Apple_Terminal", let tty, !tty.isEmpty {
            host = .terminal(tty)
        } else {
            return nil
        }

        let tmux: Tmux?
        if let pane = value("TMUX_PANE"), pane.hasPrefix("%"),
           let socket = value("TMUX")?.split(separator: ",", maxSplits: 1).first.map(String.init),
           socket.hasPrefix("/") {
            tmux = Tmux(socket: socket, pane: pane)
        } else {
            tmux = nil
        }
        return Self(host: host, tmux: tmux)
    }
}
