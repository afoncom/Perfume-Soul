import Foundation

/// The shared API card decoder. Nested cards are authoritative over legacy siblings.
struct PerfumeResponse: Decodable {
    let id: Int
    let name: String
    let brand: String
    let brandID: Int?
    let imageURL: URL?

    private enum CodingKeys: String, CodingKey {
        case perfume, id, name, brand, brandID, imageURL, perfumeName, brandName
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        if let card = try values.decodeIfPresent(PerfumeResponse.self, forKey: .perfume) {
            self = card
            return
        }
        id = try values.decode(Int.self, forKey: .id)
        name =
            try values.decodeIfPresent(String.self, forKey: .name)
            ?? values.decode(String.self, forKey: .perfumeName)
        brand =
            try values.decodeIfPresent(String.self, forKey: .brand)
            ?? values.decodeIfPresent(String.self, forKey: .brandName) ?? ""
        brandID = try values.decodeIfPresent(Int.self, forKey: .brandID)
        let location = try values.decodeIfPresent(String.self, forKey: .imageURL).flatMap(URL.init(string:))
        imageURL = location?.scheme?.lowercased() == "https" && location?.host != nil ? location : nil
    }
}
