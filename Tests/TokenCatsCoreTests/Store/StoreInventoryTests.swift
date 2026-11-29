import Foundation
import Testing
@testable import TokenCatsCore

struct StoreInventoryTests {
    @Test func startsOwningOnlyTheDefaultBackground() throws {
        let file = JSONFile<StoreInventory>(url: try makeTempDirectory().appendingPathComponent("inventory.json"))
        let inventory = StoreInventory.load(from: file, defaultBackground: "cozy", isNewInstall: true)
        #expect(inventory.ownedBackgrounds == ["cozy"])
        #expect(inventory.purchases.isEmpty)
    }

    @Test func keepsPurchasesAcrossLoads() throws {
        let file = JSONFile<StoreInventory>(url: try makeTempDirectory().appendingPathComponent("inventory.json"))
        var inventory = StoreInventory.load(from: file, defaultBackground: "cozy", isNewInstall: true)
        inventory.own(background: "pool")
        inventory.record(StorePurchase(at: Date(timeIntervalSince1970: 0), product: "background", price: 10, result: "pool"))
        #expect(file.save(inventory))
        let reloaded = StoreInventory.load(from: file, defaultBackground: "cozy", isNewInstall: true)
        #expect(reloaded.owns(background: "pool"))
        #expect(reloaded.purchases.count == 1)
    }

    @Test func olderFilesKeepTheCalendarUp() throws {
        let file = JSONFile<StoreInventory>(url: try makeTempDirectory().appendingPathComponent("inventory.json"))
        try Data(#"{"ownedBackgrounds":["cozy","pool"],"purchases":[]}"#.utf8).write(to: file.url)
        let inventory = StoreInventory.load(from: file, defaultBackground: "cozy", isNewInstall: true)
        #expect(inventory.decor.shows(.calendar))
        #expect(inventory.decor.shownProps == [.calendar])
        #expect(inventory.owns(background: "pool"))
    }

    @Test func aNewInstallStartsWithNothingUpAndRemembersIt() throws {
        let file = JSONFile<StoreInventory>(url: try makeTempDirectory().appendingPathComponent("inventory.json"))
        let inventory = StoreInventory.load(from: file, defaultBackground: "cozy", isNewInstall: true)
        #expect(inventory.decor.shownProps.isEmpty)
        #expect(inventory.owns(prop: .calendar))
        // The next launch has cats, so it looks like an older install; the saved file keeps the room empty.
        #expect(file.load() != nil)
        #expect(StoreInventory.load(from: file, defaultBackground: "cozy", isNewInstall: false).decor.shownProps.isEmpty)
    }

    @Test func anOlderInstallWithoutAFileKeepsTheCalendarUp() throws {
        let file = JSONFile<StoreInventory>(url: try makeTempDirectory().appendingPathComponent("inventory.json"))
        let inventory = StoreInventory.load(from: file, defaultBackground: "cozy", isNewInstall: false)
        #expect(inventory.decor.shownProps == [.calendar])
        #expect(file.load()?.decor.shows(.calendar) == true)
    }

    @Test func decorChangesAreSaved() throws {
        let file = JSONFile<StoreInventory>(url: try makeTempDirectory().appendingPathComponent("inventory.json"))
        var inventory = StoreInventory.load(from: file, defaultBackground: "cozy", isNewInstall: true)
        inventory.set(.calendar, shown: true)
        #expect(file.save(inventory))
        #expect(StoreInventory.load(from: file, defaultBackground: "cozy", isNewInstall: true).decor.shows(.calendar))
        inventory.set(.calendar, shown: false)
        #expect(file.save(inventory))
        #expect(!StoreInventory.load(from: file, defaultBackground: "cozy", isNewInstall: true).decor.shows(.calendar))
    }

    @Test func defaultBackgroundIsAlwaysOwned() throws {
        let file = JSONFile<StoreInventory>(url: try makeTempDirectory().appendingPathComponent("inventory.json"))
        try Data(#"{"ownedBackgrounds":["pool"],"purchases":[]}"#.utf8).write(to: file.url)
        #expect(StoreInventory.load(from: file, defaultBackground: "cozy", isNewInstall: true).ownedBackgrounds == ["cozy", "pool"])
    }

    @Test func ownsOnlyTheCalendarUntilAPropIsBought() throws {
        let file = JSONFile<StoreInventory>(url: try makeTempDirectory().appendingPathComponent("inventory.json"))
        var inventory = StoreInventory.load(from: file, defaultBackground: "cozy", isNewInstall: true)
        #expect(inventory.owns(prop: .calendar))
        #expect(!inventory.owns(prop: .hideCrate))
        inventory.own(prop: .hideCrate)
        #expect(file.save(inventory))
        #expect(StoreInventory.load(from: file, defaultBackground: "cozy", isNewInstall: true).owns(prop: .hideCrate))
    }

    @Test func olderFilesOwnNoBoughtProps() throws {
        let file = JSONFile<StoreInventory>(url: try makeTempDirectory().appendingPathComponent("inventory.json"))
        try Data(#"{"ownedBackgrounds":["cozy"],"purchases":[]}"#.utf8).write(to: file.url)
        let inventory = StoreInventory.load(from: file, defaultBackground: "cozy", isNewInstall: true)
        #expect(inventory.ownedProps.isEmpty)
        #expect(inventory.owns(prop: .calendar))
    }
}
