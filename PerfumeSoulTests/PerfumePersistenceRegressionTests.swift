import XCTest
@testable import PerfumeSoul

final class PerfumePersistenceRegressionTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suite: String!

    override func setUp() {
        super.setUp()
        suite = "PerfumePersistenceRegressionTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
        super.tearDown()
    }

    func testDislikingAnotherPerfumePreservesFavoriteWithoutCachedCard() {
        let service = PerfumeCollectionServiceImpl(storage: PerfumeCollectionStorageImpl(userDefaults: defaults))
        let card = Perfume(id: 42, name: "Blanche", brand: "Byredo", brandID: 7)
        service.save(card)
        let store = PerfumeStore(userDefaults: defaults)
        store.clear()

        service.dislikePerfume(id: 8)
        XCTAssertEqual(service.loadState().entries.map(\.perfumeID), [42])
        store.save([card])

        let reopened = PerfumeCollectionStorageImpl(userDefaults: defaults).loadState()
        XCTAssertEqual(reopened.savedPerfumes, [card])
        XCTAssertEqual(reopened.dislikedPerfumeIDs, [8])
    }

    func testWeeklyReadAndUnrelatedWritePreserveUnavailableCardIDs() throws {
        let json = #"{"perfumeIDs":[42,43],"reservePerfumeIDs":[44],"topPerfumeIDs":[],"weekKey":"2026-W48"}"#
        let data = Data(json.utf8)
        defaults.set(data, forKey: "weekly")
        let storage = ViewStateStorage<WeeklyRecommendationsState>(userDefaults: defaults, storableKey: "weekly")
        var state = try XCTUnwrap(storage.loadState())
        XCTAssertTrue(state.perfumes.isEmpty)
        XCTAssertEqual(defaults.data(forKey: "weekly"), data, "Reading current format must not rewrite it")
        state.topPerfumeIDs = [9]
        storage.saveState(state)
        let cards = (42...44).map { Perfume(id: $0, name: "Perfume \($0)", brand: "House") }
        PerfumeStore(userDefaults: defaults).save(cards)

        let reopened = ViewStateStorage<WeeklyRecommendationsState>(userDefaults: defaults, storableKey: "weekly")
        XCTAssertEqual(reopened.loadState()?.perfumes.map(\.id), [42, 43])
        XCTAssertEqual(reopened.loadState()?.reservePerfumes.map(\.id), [44])
        XCTAssertEqual(reopened.loadState()?.topPerfumeIDs, [9])
    }

    func testDailyReadAndUnrelatedWritePreserveUnavailableCardIDs() throws {
        let json = #"{"dayKey":"2026-11-29","currentPerfumeID":42,"currentReaction":"saved","shownPerfumeIDs":[42],"savedPerfumeIDs":[42,43],"dislikedPerfumeIDs":[]}"#
        let data = Data(json.utf8)
        defaults.set(data, forKey: "daily")
        let storage = ViewStateStorage<DailyPerfumeState>(userDefaults: defaults, storableKey: "daily")
        var state = try XCTUnwrap(storage.loadState())
        XCTAssertNil(state.currentPerfume)
        XCTAssertEqual(defaults.data(forKey: "daily"), data)
        state.dislikedPerfumeIDs = [8]
        storage.saveState(state)
        let cards = [42, 43].map { Perfume(id: $0, name: "Perfume \($0)", brand: "House") }
        PerfumeStore(userDefaults: defaults).save(cards)

        XCTAssertEqual(storage.loadState()?.currentPerfume?.id, 42)
        XCTAssertEqual(storage.loadState()?.savedPerfumes.map(\.id), [42, 43])
        XCTAssertEqual(storage.loadState()?.currentReaction, .saved)
    }

    func testPartialWeeklyMutationPreservesUnresolvedIDsAndRemovesSelectedCard() throws {
        defaults.set(Data(#"{"perfumeIDs":[42,43],"reservePerfumeIDs":[44],"topPerfumeIDs":[],"weekKey":"2026-W48"}"#.utf8), forKey: "weekly")
        let store = PerfumeStore(userDefaults: defaults)
        store.save([Perfume(id: 42, name: "Available")])
        let storage = ViewStateStorage<WeeklyRecommendationsState>(userDefaults: defaults, storableKey: "weekly")
        var state = try XCTUnwrap(storage.loadState())
        state.perfumes.removeAll { $0.id == 42 }
        storage.saveState(state)
        store.save([Perfume(id: 43, name: "Recovered"), Perfume(id: 44, name: "Reserve")])

        XCTAssertEqual(storage.loadState()?.perfumes.map(\.id), [43])
        XCTAssertEqual(storage.loadState()?.reservePerfumes.map(\.id), [44])
    }
}
