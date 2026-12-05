import CellarKit
import SwiftUI
import UIKit

// The controls shared by the cover and every menu page: house selector,
// search and settings.

/// "BEDFORD ⌄ 3 of 5 locations". Changing the house here changes it for the
/// whole app (and is remembered on this iPad).
///
/// A plain button with a popover rather than a system `Menu`: the system menu
/// draws a glass pill around its label that resizes after the house changes.
struct HouseMenu: View {
    @Environment(CollectionModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var showingChoices = false
    @State private var choosingLocationsFor: House?

    var body: some View {
        Button {
            showingChoices = true
        } label: {
            label
        }
        .buttonStyle(.plain)
        .accessibilityLabel("House: \(houseName)")
        .accessibilityHint("Choose which house's bottles to show")
        .popover(isPresented: $showingChoices, arrowEdge: .top) {
            choices
                .presentationCompactAdaptation(.popover)
        }
        .sheet(item: $choosingLocationsFor) { house in
            LocationsSheet(house: house)
        }
    }

    private var label: some View {
        HStack(spacing: 6) {
            CapsLabel(houseName, size: 15)
            Image(systemName: "chevron.down")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.accent)
            if let locationSummary, sizeClass != .compact {
                Text(locationSummary)
                    .font(Theme.italic(16))
                    .foregroundStyle(Theme.muted)
                    .padding(.leading, 4)
            }
        }
        .fixedSize()
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }

    private var choices: some View {
        VStack(alignment: .leading, spacing: 0) {
            choice("Bedford", .house(.bedford))
            choice("Estancia", .house(.estancia))
            choice("Both houses", .all)
            if case .house(let house) = model.house {
                Rectangle().fill(Theme.rule).frame(height: 1).padding(.vertical, 6)
                Button {
                    showingChoices = false
                    // Let the popover close before the sheet opens.
                    Task {
                        try? await Task.sleep(for: .milliseconds(350))
                        choosingLocationsFor = house
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "checklist")
                            .foregroundStyle(Theme.accent)
                            .frame(width: 18)
                        Text("Choose \(house.name) locations…")
                            .font(Theme.body(19))
                            .foregroundStyle(Theme.ink)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .frame(minWidth: 280)
        .background(Theme.card)
    }

    private func choice(_ name: String, _ filter: HouseFilter) -> some View {
        Button {
            model.house = filter
            showingChoices = false
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "checkmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 18)
                    .opacity(model.house == filter ? 1 : 0)
                Text(name)
                    .font(Theme.body(20, model.house == filter ? .semibold : .regular))
                    .foregroundStyle(Theme.ink)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(model.house == filter ? .isSelected : [])
    }

    /// "3 of 5 locations" when some of the house's locations are hidden.
    private var locationSummary: String? {
        guard case .house(let house) = model.house else { return nil }
        let all = model.locations(for: house)
        let shown = all.filter(model.isLocationShown).count
        return shown == all.count ? nil : "\(shown) of \(all.count) locations"
    }

    private var houseName: String {
        switch model.house {
        case .all: "Both houses"
        case .house(let house): house.name
        }
    }
}

/// The bar at the top of every page: an optional back button, the house
/// selector, then search (supplied by the page) and settings.
struct MenuTopBar<Search: View>: View {
    var showsBack = false
    @ViewBuilder var search: () -> Search
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        HStack(spacing: 4) {
            if showsBack {
                Button {
                    dismiss()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                        if sizeClass != .compact {
                            Text("Contents")
                                .font(Theme.body(19))
                        }
                    }
                    .foregroundStyle(Theme.accent)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back to contents")
                Rectangle().fill(Theme.rule).frame(width: 1, height: 22)
                    .padding(.horizontal, sizeClass == .compact ? 8 : 14)
            }
            HouseMenu()
            Spacer(minLength: 12)
            search()
            SettingsButton()
        }
    }
}

extension MenuTopBar where Search == EmptyView {
    init(showsBack: Bool = false) {
        self.init(showsBack: showsBack, search: { EmptyView() })
    }
}

/// Pins a page's top bar above its scrolling content, with the same margins
/// as the page and a hairline underneath.
struct PageBar<Content: View>: View {
    let isWide: Bool
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(.horizontal, isWide ? 64 : 24)
            .padding(.top, 6)
            .padding(.bottom, 4)
            .frame(maxWidth: 1200)
            .frame(maxWidth: .infinity)
            .background(Theme.paper.ignoresSafeArea(edges: .top))
            .overlay(alignment: .bottom) { Rectangle().fill(Theme.rule).frame(height: 1) }
    }
}

/// The gear that opens Settings.
struct SettingsButton: View {
    @State private var showing = false

    var body: some View {
        Button {
            showing = true
        } label: {
            Image(systemName: "gearshape")
                .font(.system(size: 18))
                .foregroundStyle(Theme.muted.opacity(0.7))
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Settings")
        .sheet(isPresented: $showing) {
            SettingsView()
        }
    }
}

/// The magnifying glass, as a label for a button or link.
struct SearchIcon: View {
    var isActive = false

    var body: some View {
        Image(systemName: "magnifyingglass")
            .font(.system(size: 19, weight: isActive ? .semibold : .regular))
            .foregroundStyle(isActive ? Theme.accent : Theme.muted)
            .frame(width: 44, height: 44)
    }
}

/// A search field ruled like a line on the menu, with a close button.
struct InlineSearchField: View {
    @Binding var text: String
    var prompt: String
    var onClose: (() -> Void)? = nil
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.muted)
            TextField(prompt, text: $text)
                .font(Theme.body(22))
                .foregroundStyle(Theme.ink)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($focused)
            if let onClose {
                Button {
                    onClose()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Theme.muted.opacity(0.7))
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Close search")
            }
        }
        .padding(.vertical, 4)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.ink).frame(height: 1) }
        .onAppear { focused = true }
    }
}

/// Keeps swipe-from-the-edge to go back working on pages that hide the
/// system navigation bar (it's disabled along with the bar by default).
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        viewControllers.count > 1
    }
}
