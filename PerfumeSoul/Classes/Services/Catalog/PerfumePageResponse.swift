import Foundation

struct PerfumePageResponse: Decodable {
    let items: [PerfumeResponse]
    let hasMore: Bool
}
