import Foundation

/// One purchase, kept for the record. `result` is the adopted cat's id, or the background's or prop's id.
struct StorePurchase: Codable, Equatable, Sendable {
    let at: Date
    let product: String
    let price: Int
    let result: String
}

/// What the user has bought besides cats (cats live in `cats.json`). The free default background and the calendar
/// are always owned.
struct StoreInventory: Codable, Equatable, Sendable {
    private(set) var ownedBackgrounds: Set<String>
    /// Bought props by raw value; starter props are not listed.
    private(set) var ownedProps: Set<String> = []
    private(set) var purchases: [StorePurchase] = []
    /// Props put up in the room.
    private(set) var decor: RoomDecor = .empty

    init(defaultBackground: String) {
        ownedBackgrounds = [defaultBackground]
    }

    /// Files from before props existed have no `decor`: their room had the calendar up. Files from before props
    /// were sold have no `ownedProps`.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        ownedBackgrounds = try container.decode(Set<String>.self, forKey: .ownedBackgrounds)
        purchases = try container.decodeIfPresent([StorePurchase].self, forKey: .purchases) ?? []
        decor = try container.decodeIfPresent(RoomDecor.self, forKey: .decor) ?? .calendarUp
        ownedProps = try container.decodeIfPresent(Set<String>.self, forKey: .ownedProps) ?? []
    }

    mutating func set(_ prop: RoomProp, shown: Bool) { decor.set(prop, shown: shown) }

    func owns(background id: String) -> Bool { ownedBackgrounds.contains(id) }

    mutating func own(background id: String) { ownedBackgrounds.insert(id) }

    func owns(prop: RoomProp) -> Bool { prop.isStarter || ownedProps.contains(prop.rawValue) }

    mutating func own(prop: RoomProp) { ownedProps.insert(prop.rawValue) }

    mutating func record(_ purchase: StorePurchase) { purchases.append(purchase) }

    /// With no file yet, a new install starts with nothing up. An install that already has cats was made when the
    /// calendar came up by default (a file is written only on a purchase or a prop change), so it keeps the
    /// calendar. The new inventory is saved at once, so the next launch, which has cats, reads it back instead of
    /// taking a new room for an old one.
    static func load(from file: JSONFile<StoreInventory>, defaultBackground: String,
                     isNewInstall: Bool) -> StoreInventory {
        if var saved = file.load() {
            saved.ownedBackgrounds.insert(defaultBackground)
            return saved
        }
        var inventory = StoreInventory(defaultBackground: defaultBackground)
        if !isNewInstall { inventory.decor = .calendarUp }
        file.save(inventory)
        return inventory
    }
}
