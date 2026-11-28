import Foundation

/// The only domain card for a catalog perfume. Legacy offline snapshots may lack brandID.
struct Perfume: Codable, Equatable, Identifiable {
    let id: Int
    let name: String
    let brand: String
    let brandID: Int?
    var imageURL: URL?

    init(id: Int, name: String, brand: String = "", brandID: Int? = nil, imageURL: URL? = nil) {
        self.id = id
        self.name = name
        self.brand = brand
        self.brandID = brandID
        self.imageURL = imageURL
    }

    init(response: PerfumeResponse) {
        self.init(
            id: response.id,
            name: response.name,
            brand: response.brand,
            brandID: response.brandID,
            imageURL: response.imageURL
        )
    }

    init(from decoder: Decoder) throws {
        self.init(response: try PerfumeResponse(from: decoder))
    }
}
