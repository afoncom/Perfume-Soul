import XCTest
@testable import PerfumeSoul

final class PerfumeCollectionStorageTests: XCTestCase {
    private var userDefaults: UserDefaults!
    private var suiteName: String!

    override func setUp() {
        super.setUp()
        suiteName = "PerfumeCollectionStorageTests.\(UUID().uuidString)"
        userDefaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        userDefaults.removePersistentDomain(forName: suiteName)
        userDefaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testStorageMigratesSavedAndDislikedPerfumesFromDailyState() {
        ViewStateStorage<DailyPerfumeState>(
            userDefaults: userDefaults,
            storableKey: "dailyPerfume.state"
        ).saveState(
            DailyPerfumeState(profileCalculationCacheKey: nil, dayKey: "2026-09-07", currentPerfume: nil, currentReaction: nil, shownPerfumeIDs: [], savedPerfumes: [Perfume(id: 42, name: "Blanche", brand: "Byredo")], dislikedPerfumeIDs: [8], lastShownBrand: nil)
        )

        let state = PerfumeCollectionStorageImpl(userDefaults: userDefaults).loadState()

        XCTAssertEqual(state.savedPerfumes, [Perfume(id: 42, name: "Blanche", brand: "Byredo")])
        XCTAssertEqual(state.dislikedPerfumeIDs, [8])
    }

    func testStorageRoundTripsCollectionState() {
        let storage = PerfumeCollectionStorageImpl(userDefaults: userDefaults)
        let expected = PerfumeCollectionState(savedPerfumes: [Perfume(id: 42, name: "Blanche", brand: "Byredo")], dislikedPerfumeIDs: [8])

        storage.saveState(expected)

        XCTAssertEqual(storage.loadState(), expected)
    }
    func testLegacyCollectionMigratesSourceAndReopensOfflineAfterRestart() throws {
        let json = """
        {"savedPerfumes":[{"id":42,"perfumeName":"Blanche","brandName":"Byredo","source":"manual"}],
        "dislikedPerfumeIDs":[8]}
        """
        userDefaults.set(Data(json.utf8), forKey: "perfumeCollection.state")
        let first = PerfumeCollectionStorageImpl(userDefaults: userDefaults).loadState()
        let expected = Perfume(id: 42, name: "Blanche", brand: "Byredo")
        XCTAssertEqual(first.savedPerfumes, [expected])
        XCTAssertEqual(first.entries, [PerfumeCollectionEntry(perfumeID: 42, source: "manual")])
        XCTAssertEqual(first.dislikedPerfumeIDs, [8])
        let reopened = PerfumeCollectionStorageImpl(userDefaults: userDefaults).loadState()
        XCTAssertEqual(reopened, first)
        XCTAssertEqual(PerfumeStore(userDefaults: userDefaults).perfumes(ids: [42]), [expected])
        let stored = try XCTUnwrap(userDefaults.data(forKey: "perfumeCollection.state"))
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: stored) as? [String: Any])
        XCTAssertNil(object["savedPerfumes"])
        let entry = try XCTUnwrap((object["entries"] as? [[String: Any]])?.first)
        XCTAssertEqual(entry["perfumeID"] as? Int, 42)
        XCTAssertNil(entry["perfumeName"])
        XCTAssertNil(entry["brandName"])
    }

    func testSavedCardUsesUpdatedSharedSnapshotWithoutChangingSource() {
        let storage = PerfumeCollectionStorageImpl(userDefaults: userDefaults)
        let service = PerfumeCollectionServiceImpl(storage: storage)
        service.save(Perfume(id: 42, name: "Legacy", brand: "Brand"), source: "dailyPerfume")
        let current = Perfume(id: 42, name: "Blanche", brand: "Byredo", brandID: 7)
        let store = PerfumeStore(userDefaults: userDefaults)
        store.save([current])
        store.save([Perfume(id: 42, name: "Stale", brand: "Stale")])
        let reopened = PerfumeCollectionStorageImpl(userDefaults: userDefaults).loadState()
        XCTAssertEqual(reopened.savedPerfumes, [current])
        XCTAssertEqual(reopened.entries.first?.source, "dailyPerfume")
    }

    func testLegacyDailyAndWeeklySnapshotsMigrateToSharedCardsAndReferences() throws {
        let card = #"{"id":42,"perfumeName":"Blanche","brandName":"Byredo"}"#
        let dailyJSON = """
        {"dayKey":"2026-11-28","currentPerfume":\(card),"currentReaction":"saved",
        "shownPerfumeIDs":[42],"savedPerfumes":[\(card)],"dislikedPerfumeIDs":[8],"lastShownBrand":"Byredo"}
        """
        let weeklyJSON = """
        {"perfumes":[\(card)],"reservePerfumes":[],"topPerfumeIDs":[9],"weekKey":"2026-W48"}
        """
        userDefaults.set(Data(dailyJSON.utf8), forKey: "daily")
        userDefaults.set(Data(weeklyJSON.utf8), forKey: "weekly")
        let daily = ViewStateStorage<DailyPerfumeState>(userDefaults: userDefaults, storableKey: "daily")
        let weekly = ViewStateStorage<WeeklyRecommendationsState>(userDefaults: userDefaults, storableKey: "weekly")
        XCTAssertEqual(daily.loadState()?.currentPerfume?.id, 42)
        XCTAssertEqual(weekly.loadState()?.perfumes.first?.id, 42)
        let dailyData = try XCTUnwrap(userDefaults.data(forKey: "daily"))
        let dailyObject = try XCTUnwrap(JSONSerialization.jsonObject(with: dailyData) as? [String: Any])
        XCTAssertNil(dailyObject["currentPerfume"])
        XCTAssertEqual(dailyObject["currentPerfumeID"] as? Int, 42)
        let weeklyData = try XCTUnwrap(userDefaults.data(forKey: "weekly"))
        let weeklyObject = try XCTUnwrap(JSONSerialization.jsonObject(with: weeklyData) as? [String: Any])
        XCTAssertNil(weeklyObject["perfumes"])
        XCTAssertEqual(weeklyObject["perfumeIDs"] as? [Int], [42])
        let updated = Perfume(id: 42, name: "Blanche", brand: "Byredo", brandID: 7)
        PerfumeStore(userDefaults: userDefaults).save([updated])
        XCTAssertEqual(daily.loadState()?.currentPerfume, updated)
        XCTAssertEqual(daily.loadState()?.savedPerfumes, [updated])
        XCTAssertEqual(daily.loadState()?.currentReaction, .saved)
        XCTAssertEqual(daily.loadState()?.dislikedPerfumeIDs, [8])
        XCTAssertEqual(weekly.loadState()?.perfumes, [updated])
        XCTAssertEqual(weekly.loadState()?.topPerfumeIDs, [9])
    }

}
