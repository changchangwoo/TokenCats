import Combine
import Foundation

@MainActor
final class DesktopCatModel: ObservableObject {
    static let shared = DesktopCatModel()
    @Published private(set) var selection: DesktopCatSelection
    /// Hidden for now by the system state, not by the user's choice; the selection is kept.
    @Published private(set) var temporarilyHidden = false
    enum HideReason: Hashable { case screenLocked, fullscreen }
    private var hideReasons: Set<HideReason> = []
    private var householdChanges: AnyCancellable?

    private init() {
        selection = DataFiles.live.desktopCat.load() ?? DesktopCatSelection()
        householdChanges = StoreModel.shared.$household.sink { [weak self] household in
            guard let self else { return }
            if self.selection.catID != nil && self.selection.validCat(in: household) == nil {
                self.select(nil)
            }
        }
    }

    var cat: CatResidentRecord? { selection.validCat(in: StoreModel.shared.household) }
    var visibleCatID: String? { temporarilyHidden ? nil : cat?.id }

    func select(_ id: String?) {
        let old = selection.catID
        selection.select(id, in: StoreModel.shared.household)
        if old != selection.catID { CatBondModel.shared.pausePresence(for: old) }
        save()
    }

    func setSound(_ enabled: Bool) { selection.soundEnabled = enabled; save() }

    func setSize(_ size: Double) { selection.size = size; save() }

    /// Changes what is drawn at once; `saveOpacity` writes it when the slider is let go.
    func setOpacity(_ opacity: Double) { selection.opacity = opacity }
    func saveOpacity() { save() }

    func setPosition(x: Double, y: Double) {
        selection.x = x
        selection.y = y
        save()
    }

    func setHidden(_ hidden: Bool, for reason: HideReason) {
        if hidden { hideReasons.insert(reason) } else { hideReasons.remove(reason) }
        let next = !hideReasons.isEmpty
        guard temporarilyHidden != next else { return }
        temporarilyHidden = next
        if next { CatBondModel.shared.pausePresence(for: selection.catID) }
    }

    private func save() { _ = DataFiles.live.desktopCat.save(selection) }
}
