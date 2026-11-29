import Foundation

enum PerfumeNameFormatter {
    static func nameWithBrand(_ perfume: Perfume) -> String {
        [perfume.brand, perfume.name]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}
