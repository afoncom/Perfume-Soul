import Foundation

protocol PerfumeCollectionStorage {
    func loadState() -> PerfumeCollectionState
    func saveState(_ state: PerfumeCollectionState)
    func clearState()
}

final class PerfumeCollectionStorageImpl: PerfumeCollectionStorage {
    private enum Keys {
        static let state = "perfumeCollection.state"
        static let legacyDailyState = "dailyPerfume.state"
        static let didMigrateLegacyState = "perfumeCollection.didMigrateLegacyState"
    }
    private struct StoredCollection: Codable {
        let version: Int
        let entries: [PerfumeCollectionEntry]
        let dislikedPerfumeIDs: [Int]
    }
    private struct LegacySavedEntry: Decodable {
        let perfume: Perfume
        let source: String?
        private enum CodingKeys: String, CodingKey { case source }
        init(from decoder: Decoder) throws {
            perfume = try Perfume(from: decoder)
            source = try decoder.container(keyedBy: CodingKeys.self).decodeIfPresent(String.self, forKey: .source)
        }
    }
    private struct LegacyCollection: Decodable {
        let savedPerfumes: [LegacySavedEntry]
        let dislikedPerfumeIDs: [Int]
    }

    private let userDefaults: UserDefaults
    private let perfumeStore: PerfumeStore
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    init(userDefaults: UserDefaults) {
        self.userDefaults = userDefaults
        self.perfumeStore = PerfumeStore(userDefaults: userDefaults)
        self.decoder.userInfo[.perfumeStore] = perfumeStore
    }

    func loadState() -> PerfumeCollectionState {
        if let data = userDefaults.data(forKey: Keys.state) {
            if let state = try? decoder.decode(StoredCollection.self, from: data) {
                return PerfumeCollectionState(
                    savedPerfumes: perfumeStore.perfumes(ids: state.entries.map(\.perfumeID)),
                    dislikedPerfumeIDs: state.dislikedPerfumeIDs,
                    entries: state.entries
                )
            }
            if let legacy = try? decoder.decode(LegacyCollection.self, from: data) {
                let state = PerfumeCollectionState(
                    savedPerfumes: legacy.savedPerfumes.map(\.perfume),
                    dislikedPerfumeIDs: legacy.dislikedPerfumeIDs,
                    entries: legacy.savedPerfumes.map {
                        PerfumeCollectionEntry(perfumeID: $0.perfume.id, source: $0.source)
                    }
                )
                saveState(state)
                return resolved(state)
            }
        }
        guard !userDefaults.bool(forKey: Keys.didMigrateLegacyState),
            let data = userDefaults.data(forKey: Keys.legacyDailyState),
            let legacy = try? decoder.decode(DailyPerfumeState.self, from: data)
        else { return .empty }
        let state = PerfumeCollectionState(
            savedPerfumes: legacy.savedPerfumes,
            dislikedPerfumeIDs: legacy.dislikedPerfumeIDs,
            entries: legacy.savedPerfumes.map { PerfumeCollectionEntry(perfumeID: $0.id, source: "dailyPerfume") }
        )
        saveState(state)
        userDefaults.set(true, forKey: Keys.didMigrateLegacyState)
        return resolved(state)
    }

    private func resolved(_ state: PerfumeCollectionState) -> PerfumeCollectionState {
        PerfumeCollectionState(
            savedPerfumes: perfumeStore.perfumes(ids: state.entries.map(\.perfumeID)),
            dislikedPerfumeIDs: state.dislikedPerfumeIDs,
            entries: state.entries
        )
    }

    func saveState(_ state: PerfumeCollectionState) {
        // Write cards first: interruption cannot leave a new relationship without its snapshot.
        perfumeStore.save(state.savedPerfumes)
        let records = state.savedPerfumes.map { perfume in
            state.entries.first { $0.perfumeID == perfume.id }
                ?? PerfumeCollectionEntry(perfumeID: perfume.id, source: nil)
        }
        let stored = StoredCollection(version: 2, entries: records, dislikedPerfumeIDs: state.dislikedPerfumeIDs)
        if let data = try? encoder.encode(stored) { userDefaults.set(data, forKey: Keys.state) }
    }

    func clearState() {
        userDefaults.removeObject(forKey: Keys.state)
        userDefaults.set(true, forKey: Keys.didMigrateLegacyState)
        perfumeStore.clear()
    }
}
