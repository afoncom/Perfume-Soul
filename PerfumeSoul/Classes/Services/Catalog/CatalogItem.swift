//
//  CatalogBrand.swift
//  PerfumeSoul
//
//  Created by afon.com on 18.10.2026.
//

import Foundation

struct CatalogBrand: Decodable, Identifiable, Equatable {
    let id: Int
    let name: String
}

struct CatalogPage {
    let items: [Perfume]
    let hasMore: Bool
}

struct CatalogPageResponse: Decodable {
    let items: [PerfumeResponse]
    let hasMore: Bool
}
