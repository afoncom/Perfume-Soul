import Foundation

/// Shared offline snapshots. Each card is read and written independently by catalog ID.
final class PerfumeStore {
    private static let lock = NSLock()
    private let userDefaults: UserDefaults
    private let legacyKey = "perfume.cards.v1"
    private let cardKeyPrefix = "perfume.cards.v2."

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        Self.lock.lock()
        defer { Self.lock.unlock() }
        migrateLegacyCards()
    }

    func mapAndStore(_ responses: [PerfumeResponse]) -> [Perfume] {
        let perfumes = responses.map(Perfume.init(response:))
        save(perfumes)
        return perfumes
    }

    func save(_ perfumes: [Perfume]) {
        Self.lock.lock()
        defer { Self.lock.unlock() }
        for perfume in perfumes {
            saveCard(perfume)
        }
    }

    func perfumes(ids: [Int]) -> [Perfume] {
        Self.lock.lock()
        defer { Self.lock.unlock() }
        return ids.compactMap { readCard(id: $0) }
    }

    func clear() {
        Self.lock.lock()
        defer { Self.lock.unlock() }
        userDefaults.removeObject(forKey: legacyKey)
        for key in userDefaults.dictionaryRepresentation().keys where key.hasPrefix(cardKeyPrefix) {
            userDefaults.removeObject(forKey: key)
        }
    }

    private func readCard(id: Int) -> Perfume? {
        guard let data = userDefaults.data(forKey: "\(cardKeyPrefix)\(id)") else {
            return nil
        }
        return try? JSONDecoder().decode(Perfume.self, from: data)
    }

    @discardableResult
    private func saveCard(_ perfume: Perfume) -> Bool {
        let previous = readCard(id: perfume.id)
        if perfume.brandID == nil, previous?.brandID != nil {
            return true // A legacy snapshot must not replace a complete catalog card.
        }
        let card = Perfume(
            id: perfume.id,
            name: perfume.name,
            brand: perfume.brand.isEmpty ? previous?.brand ?? "" : perfume.brand,
            brandID: perfume.brandID ?? previous?.brandID,
            imageURL: perfume.imageURL ?? previous?.imageURL
        )
        guard card != previous else {
            return true
        }
        guard let data = try? JSONEncoder().encode(card) else {
            return false
        }
        userDefaults.set(data, forKey: "\(cardKeyPrefix)\(card.id)")
        return true
    }

    private func migrateLegacyCards() {
        guard let data = userDefaults.data(forKey: legacyKey),
            let cards = try? JSONDecoder().decode([String: Perfume].self, from: data) else {
            return
        }
        for card in cards.values {
            guard saveCard(card) else {
                return
            }
        }
        userDefaults.removeObject(forKey: legacyKey)
    }
}
