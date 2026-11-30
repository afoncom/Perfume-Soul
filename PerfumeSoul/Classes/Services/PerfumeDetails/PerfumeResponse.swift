import Foundation

/// The shared API card decoder. Identity is required inside the perfume object.
struct PerfumeResponse: Decodable {
    let id: Int
    let name: String
    let brand: String
    let brandID: Int
    let imageURL: URL?

    private enum CodingKeys: String, CodingKey {
        case perfume, id, name, brand, brandID, imageURL
    }

    init(from decoder: Decoder) throws {
        let envelope = try decoder.container(keyedBy: CodingKeys.self)
        let values = try envelope.nestedContainer(keyedBy: CodingKeys.self, forKey: .perfume)
        id = try values.decode(Int.self, forKey: .id)
        name = try values.decode(String.self, forKey: .name)
        brand = try values.decode(String.self, forKey: .brand)
        brandID = try values.decode(Int.self, forKey: .brandID)
        let location = try values.decodeIfPresent(String.self, forKey: .imageURL).flatMap(URL.init(string:))
        imageURL = location?.scheme?.lowercased() == "https" && location?.host != nil ? location : nil
    }
}
