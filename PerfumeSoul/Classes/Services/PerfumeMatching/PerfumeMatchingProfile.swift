import Foundation

/// Shared flat API profile for personal, daily and recommended perfume matching.
struct PerfumeMatchingProfile: Encodable, Equatable {
    let sun: String
    let moon: String
    let ascendant: String
    let elementBalance: ElementBalance

    init(calculation: ProfileCalculation) {
        sun = calculation.natalChart.sun.sign.rawValue
        moon = calculation.natalChart.moon.sign.rawValue
        ascendant = calculation.natalChart.ascendant.sign.rawValue
        elementBalance = calculation.elementBalance
    }
}
