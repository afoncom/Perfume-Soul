import Foundation

enum PerfumeNameFormatter {
    static func nameWithBrand(_ perfume: Perfume) -> String {
        let name = perfume.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let brand = perfume.brand.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !brand.isEmpty, !name.localizedCaseInsensitiveContains(brand) else {
            return name
        }
        return name.isEmpty ? brand : "\(brand) \(name)"
    }
}
