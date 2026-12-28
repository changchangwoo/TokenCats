import SwiftUI

/// The words for adoption-box tiers.
extension StoreCatalog.Tier {
    /// The tier's name in the app's language; its English name where no translation exists.
    var title: LocalizedStringResource { LocalizedStringResource(String.LocalizationValue(name)) }
}
