import Foundation

struct SearchPerfumePageResponse: Decodable {
    let items: [PerfumeResponse]
    let hasMore: Bool
}
