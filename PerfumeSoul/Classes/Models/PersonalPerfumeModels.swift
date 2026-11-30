//
//  PersonalPerfumeModels.swift
//  PerfumeSoul
//
//  Created by afon.com on 17.04.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

struct PersonalPerfumeItem {
    let perfume: Perfume
    var id: Int { perfume.id }
    var name: String { perfume.brand }
    var subtitle: String { perfume.name }
    let matchPercentage: Int
}

struct PersonalPerfumeSection {
    let title: String
    let perfumes: [PersonalPerfumeItem]
    let description: String
}
