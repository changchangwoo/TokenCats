import SwiftUI

/// Brings the captured terminal target forward. Only a successful jump marks its result as seen.
@MainActor
func jump(to id: String, target: SessionJumpTarget?, notice: Binding<LocalizedStringResource?>) {
    Task {
        let result = await SessionJumper.jump(to: target)
        AgentHub.shared.finishJump(id, succeeded: result == .succeeded)
        if case .failed(let problem) = result {
            switch problem {
            case .missingTarget: notice.wrappedValue = "This session has no terminal address"
            case .cmuxExternalAccess: notice.wrappedValue = "Enable external socket access in cmux settings to jump to this session"
            case .permissionDenied: notice.wrappedValue = "Allow TokenCats to control Terminal in macOS settings"
            case .unsupportedTerminal: notice.wrappedValue = "This terminal is not supported yet"
            default: notice.wrappedValue = "Could not find the terminal tab"
            }
        }
    }
}
