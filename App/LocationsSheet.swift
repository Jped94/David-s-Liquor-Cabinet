import CellarKit
import SwiftUI

/// Lets the owner choose which of a house's CellarTracker locations the menu
/// shows. The choice is remembered on this iPad.
struct LocationsSheet: View {
    let house: House
    @Environment(CollectionModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let locations = model.locations(for: house)
        NavigationStack {
            List {
                Section {
                    ForEach(locations, id: \.self) { location in
                        Toggle(isOn: Binding(
                            get: { model.isLocationShown(location) },
                            set: { model.setLocation(location, shown: $0) }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(location)
                                Text(bottleCountText(location))
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .tint(Theme.accent)
                    }
                } footer: {
                    Text("Locations for open bottles in CellarTracker (like “Estancia Open”) are shown as part of their place, and their bottles count as open.")
                }

                Section {
                    Button("Show all locations") {
                        for location in locations { model.setLocation(location, shown: true) }
                    }
                    .disabled(locations.allSatisfy(model.isLocationShown))
                }
            }
            .navigationTitle("\(house.name) Locations")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func bottleCountText(_ place: String) -> String {
        let key = HouseMapping.normalize(place)
        let here = model.bottles.filter { bottle in
            !bottle.isPending && model.mapping.placeName(for: bottle.location).map(HouseMapping.normalize) == key
        }
        let count = here.reduce(0) { $0 + $1.quantity }
        let open = here.filter(RuleEnricher.isOpened).reduce(0) { $0 + $1.quantity }
        let bottles = count == 1 ? "1 bottle" : "\(count) bottles"
        return open == 0 ? bottles : "\(bottles) · \(open) open"
    }
}
