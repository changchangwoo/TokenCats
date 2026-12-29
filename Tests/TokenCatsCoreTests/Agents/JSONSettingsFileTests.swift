import Foundation
import Testing
@testable import TokenCatsCore

struct JSONSettingsFileTests {
    @Test func missingOrEmptyFileReadsAsEmptyObject() throws {
        let dir = try makeTempDirectory()
        let file = JSONSettingsFile(url: dir.appendingPathComponent("settings.json"))
        #expect(file.read() == nil)
        #expect(try JSONSettingsFile.object(from: file.read()).isEmpty)
        try Data().write(to: file.url)
        #expect(try JSONSettingsFile.object(from: file.read()).isEmpty)
    }

    @Test func brokenJSONIsReported() throws {
        #expect(throws: HookConfigError.invalidJSON) { try JSONSettingsFile.object(from: Data("{".utf8)) }
    }

    @Test func writeKeepsABackupAndPermissions() throws {
        let dir = try makeTempDirectory()
        let file = JSONSettingsFile(url: dir.appendingPathComponent("settings.json"))
        try Data("{\"a\":1}".utf8).write(to: file.url)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.url.path)
        try file.write(try JSONSettingsFile.serialize(["a": 1, "b": 2]))
        let backup = file.url.appendingPathExtension(JSONSettingsFile.backupExtension)
        #expect(try Data(contentsOf: backup) == Data("{\"a\":1}".utf8))
        #expect(try JSONSettingsFile.object(from: file.read())["b"] as? Int == 2)
        let mode = try FileManager.default.attributesOfItem(atPath: file.url.path)[.posixPermissions] as? Int
        #expect(mode == 0o600)
    }

    /// Hooks and the status line share ~/.claude/settings.json; each must leave the other's keys alone.
    @Test func hooksAndStatusLineShareOneFileWithoutClobbering() throws {
        let dir = try makeTempDirectory()
        let url = dir.appendingPathComponent("settings.json")
        try Data("{}".utf8).write(to: url)
        let hooks = HookIntegration(.claudeCode, hooksFile: url, scriptURL: dir.appendingPathComponent("tokencats-hook.py"))
        var status = StatusLineIntegration(settingsURL: url, scriptURL: dir.appendingPathComponent("tokencats-statusline.py"),
                                           originalURL: dir.appendingPathComponent("orig.json"))
        status.pythonIsUsable = { true }
        let script = dir.appendingPathComponent("bundled.py")
        try Data("#".utf8).write(to: script)
        try hooks.install(bundledScript: script)
        try status.install(bundledScript: script)
        #expect(hooks.isInstalled() && status.isInstalled())
        try hooks.uninstall()
        #expect(!hooks.isInstalled() && status.isInstalled())
        try status.uninstall()
        #expect(!hooks.isInstalled() && !status.isInstalled())
    }
}

struct AgentIntegrationTests {
    @Test func everyAgentNamesItsHooksFileAndEvents() {
        #expect(AgentIntegration.claudeCode.hooksFile.path.hasSuffix("/.claude/settings.json"))
        #expect(AgentIntegration.codex.hooksFile.path.hasSuffix("/.codex/hooks.json"))
        #expect(AgentIntegration.claudeCode.hookEvents(claudeVersion: nil).map(\.event).contains("SessionEnd"))
        #expect(AgentIntegration.claudeCode.hookEvents(claudeVersion: nil).map(\.event).contains("StopFailure"))
        #expect(!AgentIntegration.codex.hookEvents(claudeVersion: nil).map(\.event).contains("SessionEnd"))
        #expect(!AgentIntegration.codex.hookEvents(claudeVersion: nil).map(\.event).contains("StopFailure"))
        #expect(AgentIntegration.allCases.filter(\.supportsStatusLine) == [.claudeCode])
    }

    @Test func interruptIsRegisteredOnlyWhereTheAgentKnowsIt() {
        func events(_ agent: AgentIntegration, _ version: AgentVersion?) -> [String] {
            agent.hookEvents(claudeVersion: version).map(\.event)
        }
        #expect(events(.claudeCode, AgentVersion(2, 1, 335)).contains("Interrupt"))
        #expect(events(.claudeCode, AgentVersion(2, 2, 0)).contains("Interrupt"))
        #expect(!events(.claudeCode, AgentVersion(2, 1, 334)).contains("Interrupt"))
        #expect(!events(.claudeCode, nil).contains("Interrupt"))
        #expect(events(.codex, nil).contains("Interrupt"))
    }
}

struct AgentVersionTests {
    @Test func comparesPartByPartAsNumbers() throws {
        #expect(try #require(AgentVersion("2.1.99")) < AgentVersion(2, 1, 335))
        #expect(try #require(AgentVersion("2.1.335")) == AgentVersion(2, 1, 335))
        #expect(try #require(AgentVersion("3")) > AgentVersion(2, 9, 9))
        #expect(AgentVersion(2, 1) == AgentVersion(2, 1, 0))
        #expect(AgentVersion("2.1.335-beta") == nil)
        #expect(AgentVersion("") == nil)
        #expect(AgentVersion("claude") == nil)
    }
}

struct ClaudeCodeVersionTests {
    let dir: URL
    let sut: ClaudeCodeVersion

    init() throws {
        dir = try makeTempDirectory()
        sut = ClaudeCodeVersion(sessionsDirectory: dir.appendingPathComponent("sessions"),
                                launcher: dir.appendingPathComponent("bin/claude"))
        try FileManager.default.createDirectory(at: sut.sessionsDirectory, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: sut.launcher.deletingLastPathComponent(), withIntermediateDirectories: true)
    }

    private func session(_ pid: Int, version: String, startedAt: Int) throws {
        try Data(#"{"pid":\#(pid),"sessionId":"s","cwd":"/a","version":"\#(version)","startedAt":\#(startedAt)}"#.utf8)
            .write(to: sut.sessionsDirectory.appendingPathComponent("\(pid).json"))
    }

    @Test func nothingInstalledTellsNothing() {
        #expect(sut.current() == nil)
    }

    @Test func theMostRecentlyStartedSessionSpeaks() throws {
        try session(1, version: "2.1.358", startedAt: 100)
        try session(2, version: "2.1.300", startedAt: 200)
        try Data("not json".utf8).write(to: sut.sessionsDirectory.appendingPathComponent("3.json"))
        #expect(sut.current() == AgentVersion(2, 1, 300))
    }

    @Test func withoutSessionsTheLauncherLinkSpeaks() throws {
        try FileManager.default.createSymbolicLink(atPath: sut.launcher.path,
                                                   withDestinationPath: "/somewhere/versions/2.1.340")
        #expect(sut.current() == AgentVersion(2, 1, 340))
    }

    @Test func aLauncherThatIsNotAVersionedLinkTellsNothing() throws {
        try Data("#!/bin/sh".utf8).write(to: sut.launcher)
        #expect(sut.current() == nil)
    }
}
