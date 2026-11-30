import Fluent
import Vapor

/// The catalog identity shared by every perfume response.
struct PerfumeCard: Content, Equatable, Sendable {
    let id: Int
    let name: String
    let brand: String
    let brandID: Int

    init(id: Int, name: String, brand: String, brandID: Int) {
        self.id = id
        self.name = name
        self.brand = brand
        self.brandID = brandID
    }

    init?(model: PerfumeModel) {
        guard let id = model.id else {
            return nil
        }
        self.init(id: id, name: model.perfumeName, brand: model.brand.name, brandID: model.$brand.id)
    }

    init(profile: PerfumeProfile) {
        self.init(id: profile.id, name: profile.perfumeName, brand: profile.brandName, brandID: profile.brandID)
    }
}
