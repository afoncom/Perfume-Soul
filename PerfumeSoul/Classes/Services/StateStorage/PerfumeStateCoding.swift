import Foundation

/// Card-bearing state migrates legacy snapshots to shared cards plus references.
protocol PerfumeCardState: StorableViewState {
    static var legacyCardKeys: [String] { get }
}

extension CodingUserInfoKey {
    static let perfumeStore = CodingUserInfoKey(rawValue: "PerfumeSoul.perfumeStore")!
}

enum PerfumeStateCoding {
    static func resolve(legacy: [Perfume], ids: [Int]?, store: PerfumeStore?) -> [Perfume] {
        guard let store else {
            return legacy
        }
        store.save(legacy)
        return store.perfumes(ids: ids ?? legacy.map(\.id))
    }

    /// A display edit removes only known cards, retaining references that could not be resolved.
    static func updatingIDs(_ ids: [Int], from previous: [Perfume], to current: [Perfume]) -> [Int] {
        let currentIDs = current.map(\.id)
        if ids == previous.map(\.id) {
            return currentIDs
        }
        let removedIDs = Set(previous.map(\.id)).subtracting(currentIDs)
        var result = ids.filter { !removedIDs.contains($0) }
        var seen = Set(result)
        result.append(contentsOf: currentIDs.filter { seen.insert($0).inserted })
        return result
    }
}
