import Foundation
import Testing
import Vapor
import VaporTesting
import XCTFluent
@testable import PerfumeSoulBackend

struct PerfumeCardContractTests {
    @Test("Search, catalog and details expose the same catalog card")
    func catalogIdentityAcrossRoutes() async throws {
        var cards: [[String: Any]] = []
        for path in ["/perfumes?searchText=Velvet", "/catalog/perfumes", "/perfumes/42/notes"] {
            let database = ArrayTestDatabase()
            database.append([PerfumeModel(id: 42, perfumeName: "Velvet", brandID: 17)])
            database.append([BrandModel(id: 17, name: "House")])
            if path.hasSuffix("notes") {
                database.append([])
                database.append([])
            }
            try await withApp { app in
                app.databases.use(database.configuration, as: .psql)
                try routes(app)
                try await app.testing().test(.GET, path) { response in
                    #expect(response.status == .ok)
                    let body = try #require(JSONSerialization.jsonObject(with: Data(response.body.string.utf8)) as? [String: Any])
                    let item = (body["items"] as? [[String: Any]])?.first ?? body
                    let card = try #require(item["perfume"] as? [String: Any])
                    #expect(card["id"] as? Int == 42)
                    #expect(card["name"] as? String == "Velvet")
                    #expect(card["brand"] as? String == "House")
                    #expect(card["brandID"] as? Int == 17)
                    #expect(card.count == 4)
                    for key in ["id", "name", "brand", "brandID", "perfumeName", "brandName"] {
                        #expect(item[key] == nil, "Identity must appear only in perfume")
                    }
                    cards.append(card)
                    if !path.hasSuffix("notes") {
                        for key in ["topNotes", "middleNotes", "baseNotes", "accords", "fullStory"] {
                            #expect(item[key] == nil)
                        }
                    }
                }
            }
        }
        #expect(cards.count == 3)
    }

    @Test("Recommendation profile carries the SQL catalog brand identity")
    func recommendationIdentity() async throws {
        let rowJSON = #"{"id":42,"perfume_name":"Velvet","brand_name":"House","brand_id":17,"market_segment":"daily","notes_json":"[{\"id\":5,\"name\":\"Бергамот\",\"nameEnglish\":\"Bergamot\",\"noteType\":\"top\",\"sortOrder\":0}]","accords_json":"[]"}"#
        let profile = try JSONDecoder().decode(SimilarPerfumeProfileRow.self, from: Data(rowJSON.utf8)).makeProfile(language: "en")
        let recommendations = try await PerfumeRecommendationLoader.loadRecommendations(
            selectedPerfumeProfiles: [PerfumeProfile(id: 1, perfumeName: "Selected", brandName: "Other", brandID: 1, topNotes: ["Бергамот"])],
            scoreRanges: ScoreRanges(longevityValues: [0, 10], sillageValues: [0, 10]),
            pageSize: 10
        ) { _, _ in [profile] }
        let item = try #require(recommendations.first)
        let body = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(item)) as? [String: Any])
        let card = try #require(body["perfume"] as? [String: Any])
        #expect(card["id"] as? Int == 42)
        #expect(card["brandID"] as? Int == 17)
        #expect(card["brand"] as? String == "House")
        #expect(card["name"] as? String == "Velvet")
        #expect(body["matchingNotes"] as? [String] == ["Бергамот"])
        #expect(body["matchingNoteKeys"] as? [String] == ["bergamot"])
        for key in ["id", "name", "brand", "brandID", "perfumeName", "brandName"] {
            #expect(body[key] == nil)
        }
        for key in ["topNotes", "middleNotes", "baseNotes", "accords", "fullStory"] { #expect(body[key] == nil) }
    }
    @Test("Personal, daily and recommended candidates retain the catalog card")
    func candidateIdentity() async throws {
        let rowJSON = #"{"id":42,"perfume_name":"Velvet","brand_name":"House","brand_id":17,"market_segment":"daily","notes_json":"[]","accords_json":"[{\"name\":\"fresh\",\"weight\":1}]"}"#
        let profile = try JSONDecoder().decode(SimilarPerfumeProfileRow.self, from: Data(rowJSON.utf8)).makeProfile(language: "en")
        let balance = ElementBalance(fire: 0, earth: 0, air: 100, water: 0)
        let personal = try await PersonalPerfumeLoader.loadRecommendations(
            request: PersonalPerfumesRequest(sun: .aquarius, moon: .aquarius, ascendant: .aquarius, elementBalance: balance),
            marketSegment: .daily,
            pageSize: 10
        ) { _, _ in [profile] }
        let daily = try await DailyPerfumeCandidateLoader.loadCandidates(
            request: DailyPerfumeCandidatesRequest(
                sun: .aquarius,
                moon: .aquarius,
                ascendant: .aquarius,
                elementBalance: balance,
                excludedPerfumeIDs: [],
                lastShownBrand: nil,
                limit: 10
            ),
            pageSize: 10
        ) { _, _ in [profile] }
        let recommended = RecommendedPerfumeCandidateLoader.candidatesApplyingBrandCap(daily, limit: 10)
        let payloads = [
            try JSONEncoder().encode(#require(personal.first)),
            try JSONEncoder().encode(#require(daily.first)),
            try JSONEncoder().encode(#require(recommended.first))
        ]
        for payload in payloads {
            let body = try #require(JSONSerialization.jsonObject(with: payload) as? [String: Any])
            let card = try #require(body["perfume"] as? [String: Any])
            #expect(card["id"] as? Int == 42)
            #expect(card["brandID"] as? Int == 17)
            #expect(card["brand"] as? String == "House")
            #expect(card["name"] as? String == "Velvet")
            for key in ["id", "name", "brand", "brandID", "perfumeName", "brandName"] {
                #expect(body[key] == nil)
            }
            for key in ["topNotes", "middleNotes", "baseNotes", "accords", "fullStory"] { #expect(body[key] == nil) }
        }
    }

}
