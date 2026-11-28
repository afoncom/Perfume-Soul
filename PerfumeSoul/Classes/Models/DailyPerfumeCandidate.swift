import Foundation

struct DailyPerfumeCandidate: Equatable {
    let perfume: Perfume
    let natalScore: Double
    var id: Int { perfume.id }
    init(perfume: Perfume, natalScore: Double) {
        self.perfume = perfume
        self.natalScore = natalScore
    }
    init(response: DailyPerfumeCandidateResponse) {
        perfume = Perfume(response: response.perfume)
        natalScore = response.natalScore
    }
}
