import SwiftUI

/// The words for cat coats and the numbered names built from them.
extension CatDisplayName {
    /// "Cheese", or the coat id itself for a coat added later without a name.
    static func coatTitle(_ coat: String) -> LocalizedStringResource {
        switch coat {
        case "black": return "Black"
        case "white": return "White"
        case "cheese": return "Cheese"
        case "tuxedo": return "Tuxedo"
        case "tabby": return "Tabby"
        case "split": return "Calico"
        case "siamese": return "Siamese"
        case "cream": return "Cream"
        case "dragon-li": return "Dragon Li"
        case "foxfire": return "Foxfire"
        case "norwegian": return "Norwegian"
        case "panda": return "Panda Cat"
        case "sphynx": return "Sphynx"
        default: return LocalizedStringResource(String.LocalizationValue(coat))
        }
    }

    var coatName: LocalizedStringResource { Self.coatTitle(coat) }

    /// The given name, or "Cheese" or "Cheese 2".
    var text: LocalizedStringResource {
        if let custom { return "\(custom)" }
        return ordinal.map { "\(coatName) \($0)" } ?? coatName
    }
}
