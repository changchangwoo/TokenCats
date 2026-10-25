import Foundation

/// The outdoor cat is an owned room cat, never an agent-session identity.
struct DesktopCatSelection: Codable, Equatable, Sendable {
    var catID: String? = nil
    var soundEnabled = true
    var x: Double? = nil
    var y: Double? = nil

    mutating func select(_ id: String?, in household: CatHousehold) {
        catID = id.flatMap { chosen in
            household.roomResidents.contains(where: { $0.id == chosen }) ? chosen : nil
        }
    }

    func validCat(in household: CatHousehold) -> CatResidentRecord? {
        household.roomResidents.first { $0.id == catID }
    }
}
