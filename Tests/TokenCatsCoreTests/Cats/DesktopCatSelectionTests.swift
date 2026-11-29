import Foundation
import Testing
@testable import TokenCatsCore

@Suite struct DesktopCatSelectionTests {
    @Test func onlyAnOwnedRoomCatCanLeave() {
        let household = CatHousehold(residents: [
            CatResidentRecord(id: "black-1", coat: "black"),
            CatResidentRecord(id: "cream-1", coat: "cream", inRoom: false),
        ])
        var selection = DesktopCatSelection()
        selection.select("cream-1", in: household)
        #expect(selection.catID == nil)
        selection.select("black-1", in: household)
        #expect(selection.validCat(in: household)?.id == "black-1")
        selection.select("missing", in: household)
        #expect(selection.catID == nil)
    }

    @Test func oldOutdoorCatDoesNotAccrueDuringAnAbsence() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        var book = CatBondBook()
        book.accruePresence(for: ["black-1"], now: start)
        book.accruePresence(for: ["black-1"], now: start.addingTimeInterval(60))
        #expect(book.record(of: "black-1").points == 4)
        book.pausePresence(for: "black-1")
        book.accruePresence(for: ["black-1"], now: start.addingTimeInterval(3600))
        #expect(book.record(of: "black-1").points == 4)
    }

    @Test func sleepGapDoesNotEarnPresence() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        var book = CatBondBook()
        book.accruePresence(for: ["black-1"], now: start)
        book.accruePresence(for: ["black-1"], now: start.addingTimeInterval(3600))
        #expect(book.record(of: "black-1").points == 0)
        book.accruePresence(for: ["black-1"], now: start.addingTimeInterval(3660))
        #expect(book.record(of: "black-1").points == 4)
    }
}

extension DesktopCatSelectionTests {
    @Test func aFileFromBeforeSizesStillLoadsAtTheDefaultSize() throws {
        let old = Data(#"{"catID":"black-1","soundEnabled":false,"x":10,"y":20}"#.utf8)
        let selection = try JSONDecoder().decode(DesktopCatSelection.self, from: old)
        #expect(selection.catID == "black-1")
        #expect(selection.catSize == 96)
    }

    @Test func aSavedSizeSnapsToAnOfferedOne() {
        var selection = DesktopCatSelection()
        selection.size = 200
        #expect(selection.catSize == 192)
        selection.size = 10_000
        #expect(selection.catSize == 384)
    }

    @Test func opacityDefaultsToSolidAndNeverReachesInvisible() {
        var selection = DesktopCatSelection()
        #expect(selection.catOpacity == 1)
        selection.opacity = 0
        #expect(selection.catOpacity == 0.2)
        selection.opacity = 0.55
        #expect(selection.catOpacity == 0.55)
    }
}
