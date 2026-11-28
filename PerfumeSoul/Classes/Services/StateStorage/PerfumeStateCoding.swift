import Foundation

/// Card-bearing state migrates legacy snapshots to shared cards plus references.
protocol PerfumeCardState: StorableViewState {}

extension CodingUserInfoKey {
    static let perfumeStore = CodingUserInfoKey(rawValue: "PerfumeSoul.perfumeStore")!
}

enum PerfumeStateCoding {
    static func resolve(legacy: [Perfume], ids: [Int]?, store: PerfumeStore?) -> [Perfume] {
        guard let store else { return legacy }
        store.save(legacy)
        return store.perfumes(ids: ids ?? legacy.map(\.id))
    }
}
