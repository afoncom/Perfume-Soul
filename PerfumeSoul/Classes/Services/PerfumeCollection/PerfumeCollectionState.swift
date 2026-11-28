import Foundation

/// A saved relationship contains no copy of the perfume card.
struct PerfumeCollectionEntry: Codable, Equatable {
    let perfumeID: Int
    let source: String?
}

/// Read projection joining saved relationships with the common local card store.
struct PerfumeCollectionState: Equatable {
    var savedPerfumes: [Perfume]
    var dislikedPerfumeIDs: [Int]
    var entries: [PerfumeCollectionEntry]

    init(savedPerfumes: [Perfume], dislikedPerfumeIDs: [Int], entries: [PerfumeCollectionEntry]? = nil) {
        self.savedPerfumes = savedPerfumes
        self.dislikedPerfumeIDs = dislikedPerfumeIDs
        self.entries = entries ?? savedPerfumes.map { PerfumeCollectionEntry(perfumeID: $0.id, source: nil) }
    }

    static let empty = PerfumeCollectionState(savedPerfumes: [], dislikedPerfumeIDs: [])
}
