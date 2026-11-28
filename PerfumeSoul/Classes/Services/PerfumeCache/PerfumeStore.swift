import Foundation

/// Shared persistent card snapshots, keyed by catalog ID. Read on every access so modules agree.
final class PerfumeStore {
    private static let lock = NSLock()
    private let userDefaults: UserDefaults
    private let key = "perfume.cards.v1"

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    func mapAndStore(_ responses: [PerfumeResponse]) -> [Perfume] {
        let perfumes = responses.map(Perfume.init(response:))
        save(perfumes)
        return perfumes
    }

    func save(_ perfumes: [Perfume]) {
        Self.lock.lock()
        defer { Self.lock.unlock() }
        var cards = readCards()
        for perfume in perfumes {
            let previous = cards[String(perfume.id)]
            if perfume.brandID == nil, previous?.brandID != nil {
                continue  // A legacy snapshot must not replace a complete catalog card.
            }
            cards[String(perfume.id)] = Perfume(
                id: perfume.id,
                name: perfume.name,
                brand: perfume.brand.isEmpty ? previous?.brand ?? "" : perfume.brand,
                brandID: perfume.brandID ?? previous?.brandID,
                imageURL: perfume.imageURL ?? previous?.imageURL
            )
        }
        if let data = try? JSONEncoder().encode(cards) {
            userDefaults.set(data, forKey: key)
        }
    }

    func perfumes(ids: [Int]) -> [Perfume] {
        Self.lock.lock()
        defer { Self.lock.unlock() }
        let cards = readCards()
        return ids.compactMap { cards[String($0)] }
    }

    func clear() {
        Self.lock.lock()
        defer { Self.lock.unlock() }
        userDefaults.removeObject(forKey: key)
    }

    private func readCards() -> [String: Perfume] {
        guard let data = userDefaults.data(forKey: key),
            let cards = try? JSONDecoder().decode([String: Perfume].self, from: data)
        else { return [:] }
        return cards
    }
}
