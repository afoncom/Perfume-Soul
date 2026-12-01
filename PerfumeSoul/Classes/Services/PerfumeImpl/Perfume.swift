//
//  PerfumeImpl.swift
//  PerfumeSoul
//
//  Created by afon.com on 01.12.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import Foundation

struct Perfume: Equatable {
    let name: String
    let id: Int
    let brand: String
    let brandID: Int
    let imageURL: URL

    init(
        name: String,
        id: Int,
        brand: String,
        brandID: Int,
        imageURL: URL
    ) {
        self.name = name
        self.id = id
        self.brand = brand
        self.brandID = brandID
        self.imageURL = imageURL
    }
}

extension Perfume: DatabaseStorable {
    init?(storableModel: CDPerfume) {
        self.name = storableModel.name ?? ""
        self.id = storableModel.id
        self.brand = storableModel.brand
        self.brandID = storableModel.brandID
        self.imageURL = storableModel.imageURL
    }
}

extension CDPerfume: CDModel {
    func update(by model: Profile) {
        
    }
}

extension Perfume {
    
}
