import Foundation

/// A house the collection is spread across (e.g. "Bedford", "Estancia").
public struct House: Hashable, Codable, Sendable, Identifiable, CustomStringConvertible {
    public var name: String
    public init(_ name: String) { self.name = name }
    public var id: String { name }
    public var description: String { name }

    public static let bedford = House("Bedford")
    public static let estancia = House("Estancia")
}

/// Maps CellarTracker `Location` values to houses.
///
/// Matching ignores case and surrounding whitespace. The owner can edit the
/// mapping in admin mode. Any location that isn't mapped shows up in
/// `unmappedLocations(in:)` so it can be assigned.
public struct HouseMapping: Hashable, Codable, Sendable {
    /// Normalized location name → house.
    public private(set) var assignments: [String: House]
    /// Normalized location name → the name as written in the mapping.
    private var names: [String: String] = [:]

    public init(_ assignments: [String: House] = [:]) {
        self.assignments = [:]
        for (location, house) in assignments { assign(location, to: house) }
    }

    /// Lowercased and trimmed, the form locations are compared in.
    public static func normalize(_ location: String) -> String {
        location.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    public mutating func assign(_ location: String, to house: House?) {
        let key = Self.normalize(location)
        assignments[key] = house
        names[key] = house == nil ? nil : location.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The place a location stands for. CellarTracker locations for open
    /// bottles are often a place plus "open" ("Estancia Open", "Open in Owl's
    /// perch"): those show as the place itself ("Estancia", "Owl's Perch"),
    /// and the bottles count as open. A location only folds into another one
    /// the mapping knows, so "194 Opened" stays as it is.
    public func placeName(for location: String?) -> String? {
        guard let location = location?.trimmingCharacters(in: .whitespacesAndNewlines), !location.isEmpty else {
            return nil
        }
        let key = Self.normalize(location)
        let base = Self.withoutOpen(key)
        if base != key, !base.isEmpty, assignments[base] != nil {
            return names[base] ?? location
        }
        return location
    }

    /// "open in owl's perch" → "owl's perch", "estancia open" → "estancia".
    static func withoutOpen(_ normalized: String) -> String {
        var words = normalized.split(separator: " ").map(String.init).filter { $0 != "open" && $0 != "opened" }
        if words.first == "in" || words.first == "at" { words.removeFirst() }
        return words.joined(separator: " ")
    }

    public func house(forLocation location: String?) -> House? {
        guard let location else { return nil }
        return assignments[Self.normalize(location)]
    }

    public var houses: [House] {
        Array(Set(assignments.values)).sorted { $0.name < $1.name }
    }

    /// The CellarTracker locations in `bottles` that show as `place`.
    public func locations(showingAs place: String, in bottles: [BottleRecord]) -> Set<String> {
        let key = Self.normalize(place)
        var result: Set<String> = [place]
        for location in Set(bottles.compactMap(\.location)) where placeName(for: location).map(Self.normalize) == key {
            result.insert(location)
        }
        return result
    }

    /// Distinct locations in `bottles` that aren't assigned to a house.
    public func unmappedLocations(in bottles: [BottleRecord]) -> [String] {
        let unmapped = bottles.compactMap(\.location).filter { house(forLocation: $0) == nil }
        return Array(Set(unmapped)).sorted()
    }

    /// The places in `bottles` that belong to `house` (open-bottle locations
    /// folded into their place, see `placeName`), most bottles first.
    /// Pending bottles are ignored.
    public func locations(for house: House, in bottles: [BottleRecord]) -> [String] {
        var counts: [String: Int] = [:]
        var names: [String: String] = [:]
        for bottle in bottles where !bottle.isPending {
            guard let location = bottle.location, self.house(forLocation: location) == house,
                  let place = placeName(for: location)
            else { continue }
            let key = Self.normalize(place)
            counts[key, default: 0] += bottle.quantity
            if names[key] == nil { names[key] = place }
        }
        return counts.keys
            .sorted { (counts[$0] ?? 0, $1) > (counts[$1] ?? 0, $0) }
            .compactMap { names[$0] }
    }

    /// The default mapping for David's collection.
    public static let `default` = HouseMapping([
        "Estancia": .estancia,
        "Estancia Open": .estancia,
        "Owl's Perch": .bedford,
        "Open in Owl's perch": .bedford,
        "Cellar": .bedford,
        "Basement": .bedford,
        "194 Opened": .bedford,
    ])
}
