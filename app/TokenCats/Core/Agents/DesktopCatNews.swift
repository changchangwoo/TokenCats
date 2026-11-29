import Foundation

/// What the desktop cat says out loud about a session. Working is not news.
enum DesktopCatNews: Equatable, Sendable {
    case needsApproval, error, done
}
