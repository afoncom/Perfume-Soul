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
        // Legacy aliases belong only to local snapshots, never to the API decoder.
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let legacy = try decoder.container(keyedBy: LegacyKeys.self)
        id = try values.decode(Int.self, forKey: .id)
        name = try values.decodeIfPresent(String.self, forKey: .name)
            ?? legacy.decode(String.self, forKey: .perfumeName)
        brand = try values.decodeIfPresent(String.self, forKey: .brand)
            ?? legacy.decodeIfPresent(String.self, forKey: .brandName) ?? ""
        brandID = try values.decodeIfPresent(Int.self, forKey: .brandID)
        imageURL = try values.decodeIfPresent(URL.self, forKey: .imageURL)
    }

    private enum CodingKeys: String, CodingKey { case id, name, brand, brandID, imageURL }
    private enum LegacyKeys: String, CodingKey { case perfumeName, brandName }
}
