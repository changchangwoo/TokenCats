import SwiftUI

/// The words for room backgrounds.
extension RoomThemeCatalog.Background {
    /// The background's name in the app's language; its English name where no translation exists.
    var title: LocalizedStringResource { LocalizedStringResource(String.LocalizationValue(name)) }
}
