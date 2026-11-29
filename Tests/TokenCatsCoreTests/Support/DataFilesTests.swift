import Foundation
import Testing
@testable import TokenCatsCore

struct DataFilesTests {
    /// The one place a data file name is spelled: every model asks here instead of concatenating strings.
    @Test func namesEveryFileOnce() throws {
        let files = DataFiles(directory: URL(fileURLWithPath: "/tmp/x"))
        #expect(files.cats.url.lastPathComponent == "cats.json")
        #expect(files.churu.url.lastPathComponent == "churu.json")
        #expect(files.inventory.url.lastPathComponent == "inventory.json")
        #expect(files.uiDisplay.url.lastPathComponent == "ui-display.json")
        #expect(files.profileSync.url.lastPathComponent == "profile-sync.json")
        #expect(files.dailyHistory.url.lastPathComponent == "daily-history.json")
        #expect(files.results.url.lastPathComponent == "results.json")
        #expect(files.sessions.url.lastPathComponent == "sessions.json")
        #expect(files.bonds.url.lastPathComponent == "bonds.json")
        #expect(files.desktopCat.url.lastPathComponent == "desktop-cat.json")
    }

    /// A backup carries exactly the user's data, and the list lives with the file names.
    @Test func backupCarriesTheUserDataFiles() {
        #expect(Backup.files == DataFiles.userDataNames)
        #expect(Set(DataFiles.userDataNames) == ["cats.json", "churu.json", "inventory.json", "ui-display.json",
                                                 "profile-sync.json", "bonds.json", "desktop-cat.json"])
    }

    @Test func liveFilesSitInTheSupportDirectory() {
        #expect(DataFiles.live.directory == AppPaths.supportDirectory)
    }

    @Test func olderBackupClearsDesktopSelectionOnRestore() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let live = root.appendingPathComponent("live")
        let old = root.appendingPathComponent("old")
        try FileManager.default.createDirectory(at: live, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: old, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        try Data("old cats".utf8).write(to: old.appendingPathComponent("cats.json"))
        try Data("new cats".utf8).write(to: live.appendingPathComponent("cats.json"))
        try Data("selected cat".utf8).write(to: live.appendingPathComponent("desktop-cat.json"))
        let aside = try Backup.restore(from: old, into: live)
        #expect(!FileManager.default.fileExists(atPath: live.appendingPathComponent("desktop-cat.json").path))
        #expect(FileManager.default.fileExists(atPath: aside.appendingPathComponent("desktop-cat.json").path))
    }
}
