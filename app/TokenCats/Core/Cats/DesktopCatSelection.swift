import Foundation

/// The outdoor cat is an owned room cat, never an agent-session identity.
struct DesktopCatSelection: Codable, Equatable, Sendable {
    var catID: String? = nil
    var soundEnabled = true
    var x: Double? = nil
    var y: Double? = nil
    /// Side of the drawn cat in points; nil in files written before sizes existed.
    var size: Double? = nil

    /// How solid the cat is drawn, 0.2...1; nil (solid) in files written before the setting existed.
    var opacity: Double? = nil
    static let opacityRange = 0.2...1.0

    /// The saved opacity kept inside the offered range, so the cat can never be made invisible.
    var catOpacity: Double {
        min(max(opacity ?? 1, Self.opacityRange.lowerBound), Self.opacityRange.upperBound)
    }

    /// Small, medium and large: half, whole and one and a half times the 96px art.
    static let sizes: [Double] = [48, 96, 144]
    static let defaultSize: Double = 96

    /// "small", "medium" or "large" for an offered size; the screens say it in the user's language.
    enum SizeName: Sendable { case small, medium, large }
    static func name(of size: Double) -> SizeName { size < 96 ? .small : size > 96 ? .large : .medium }

    /// The saved size snapped to the nearest offered one.
    var catSize: Double {
        guard let size else { return Self.defaultSize }
        return Self.sizes.min { abs($0 - size) < abs($1 - size) } ?? Self.defaultSize
    }

    mutating func select(_ id: String?, in household: CatHousehold) {
        catID = id.flatMap { chosen in
            household.roomResidents.contains(where: { $0.id == chosen }) ? chosen : nil
        }
    }

    func validCat(in household: CatHousehold) -> CatResidentRecord? {
        household.roomResidents.first { $0.id == catID }
    }
}
