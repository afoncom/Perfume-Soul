import XCTest

@testable import PerfumeSoul

final class PerfumeFlowTests: XCTestCase {
    @MainActor
    func testSavedEntriesDriveCatalogAndDetailsWithMissingCache() async throws {
        let suite = "tests.perfume.partial-cache.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let storage = PerfumeCollectionStorageImpl(userDefaults: defaults)
        let state = PerfumeCollectionState(
            savedPerfumes: [], dislikedPerfumeIDs: [], entries: [PerfumeCollectionEntry(perfumeID: 42)]
        )
        storage.saveState(state)
        let collection = PerfumeCollectionServiceImpl(storage: storage)
        let perfume = Perfume(id: 42, name: "Blanche", brand: "Byredo", brandID: 7)
        let offline = OfflineCardNetwork()
        let catalog = SearchPerfumeViewModel()
        catalog.tab = .saved
        let catalogPresenter = SearchPerfumePresenterImpl(
            viewModel: catalog,
            router: OfflineCardRouter(),
            catalogService: offline,
            searchPerfumeService: offline,
            collectionService: collection,
            favoritesStorage: CatalogFavoritesStorage(userDefaults: defaults)
        )
        await catalogPresenter.onAppear()
        XCTAssertEqual(catalog.savedIDs, [42])
        XCTAssertTrue(catalog.displayedPerfumes.isEmpty)
        catalogPresenter.toggleSaved(perfume)
        XCTAssertTrue(collection.loadState().entries.isEmpty)

        storage.saveState(state)
        let details = PerfumeDetailsViewModel(perfume: perfume)
        let detailsPresenter = PerfumeDetailsPresenterImpl(
            viewModel: details,
            router: OfflineDetailsRouter(),
            perfumeDetailsService: offline,
            collectionService: collection
        )
        await detailsPresenter.onAppear()
        XCTAssertTrue(details.isSaved)
        detailsPresenter.savePerfume()
        XCTAssertFalse(details.isSaved)
        XCTAssertTrue(collection.loadState().entries.isEmpty)
    }

    @MainActor
    func testSavedCardReopensInCabinetAndSavedTabWithoutNetwork() async throws {
        let suite = "tests.perfume.offline.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let perfume = Perfume(id: 42, name: "Blanche", brand: "Byredo", brandID: 7)
        PerfumeCollectionServiceImpl(storage: PerfumeCollectionStorageImpl(userDefaults: defaults))
            .save(perfume)
        // Fresh service/store instances simulate a process restart; all network fakes fail.
        let collection = PerfumeCollectionServiceImpl(storage: PerfumeCollectionStorageImpl(userDefaults: defaults))
        let router = OfflineCardRouter()
        let cabinet = CabinetViewModel()
        let cabinetPresenter = CabinetPresenterImpl(viewModel: cabinet, router: router, collectionService: collection)
        cabinetPresenter.onAppear()
        XCTAssertEqual(cabinet.state, .content([perfume]))
        cabinetPresenter.perfumeTapped(perfume)
        XCTAssertEqual(router.opened, perfume)

        let saved = SearchPerfumeViewModel()
        saved.tab = .saved
        let offline = OfflineCardNetwork()
        let savedPresenter = SearchPerfumePresenterImpl(
            viewModel: saved,
            router: router,
            catalogService: offline,
            searchPerfumeService: offline,
            collectionService: collection,
            favoritesStorage: CatalogFavoritesStorage(userDefaults: defaults)
        )
        await savedPresenter.onAppear()
        XCTAssertEqual(saved.displayedPerfumes, [perfume])
        savedPresenter.perfumeTapped(perfume)
        XCTAssertEqual(router.opened, perfume)
        XCTAssertEqual(offline.requests, 0)

        let details = PerfumeDetailsViewModel(perfume: try XCTUnwrap(router.opened))
        await PerfumeDetailsPresenterImpl(
            viewModel: details,
            router: OfflineDetailsRouter(),
            perfumeDetailsService: offline,
            collectionService: collection
        ).onAppear()
        XCTAssertNotNil(details.errorMessage)
        XCTAssertEqual(details.displayPerfume, perfume)
        XCTAssertTrue(details.isSaved)
    }

    @MainActor
    func testComparisonLoadsBothIDsThroughTheSameDetailsDecoderAsDetailsScreen() async throws {
        let manager = CardDetailsManager()
        let service = PerfumeDetailsServiceImpl(requestManager: manager)
        let comparison = ComparePerfumesViewModel()
        let presenter = ComparePerfumesPresenterImpl(
            viewModel: comparison,
            router: CardComparisonRouter(),
            perfumeDetailsService: service,
            searchPerfumeService: OfflineCardNetwork(),
            comparePerfumeSelectionService: ComparePerfumeSelectionServiceImpl()
        )
        presenter.searchResultTapped(Perfume(id: 42, name: "One", brand: "Brand", brandID: 7), for: .left)
        presenter.searchResultTapped(Perfume(id: 43, name: "Two", brand: "Brand", brandID: 7), for: .right)
        XCTAssertEqual(comparison.selectionTitle(for: .left), "Brand One")
        XCTAssertEqual(comparison.leftSearchText, "Brand One")
        XCTAssertTrue(comparison.selectionAccessibilityLabel(for: .left).contains("Brand One"))
        await presenter.compareTapped()
        let details = try await service.requestPerfumeDetails(perfumeID: 42)
        XCTAssertEqual(comparison.leftPerfume?.perfume, details.perfume)
        XCTAssertEqual(comparison.leftPerfume?.topNotes, details.topNotes)
        XCTAssertEqual(comparison.leftPerfume?.topNotes, ["Bergamot"])
        XCTAssertEqual(comparison.rightPerfume?.id, 43)
        let paths = await manager.paths
        XCTAssertEqual(paths.filter { $0 == "/perfumes/42/notes" }.count, 2)
        XCTAssertEqual(paths.filter { $0 == "/perfumes/43/notes" }.count, 1)
    }
}

private final class OfflineCardRouter: CabinetRouter, SearchPerfumeRouter {
    var opened: Perfume?
    func showPerfumeDetailsScreen(perfume: Perfume) { opened = perfume }
}
private final class OfflineDetailsRouter: PerfumeDetailsRouter {}
private final class CardComparisonRouter: ComparePerfumesRouter {}

private final class OfflineCardNetwork: CatalogService, SearchPerfumeService, PerfumeDetailsService {
    var requests = 0
    func brands() async throws -> [CatalogBrand] {
        requests += 1
        throw URLError(.notConnectedToInternet)
    }
    func perfumes(search: String, brandID: Int?, offset: Int) async throws -> CatalogPage {
        requests += 1
        throw URLError(.notConnectedToInternet)
    }
    func requestPerfumes(searchText: String, offset: Int, limit: Int) async throws -> SearchPerfumePage {
        requests += 1
        throw URLError(.notConnectedToInternet)
    }
    func recordUnfoundSearch(query: String, context: PerfumeSearchContext) async {}
    func requestPerfumeDetails(perfumeID: Int) async throws -> PerfumeDetails {
        requests += 1
        throw URLError(.notConnectedToInternet)
    }
}

private actor CardDetailsManager: RequestManager {
    var paths: [String] = []
    func sendRequest<Response: Decodable>(request: Request) async throws -> Response {
        paths.append(request.path)
        let id = try XCTUnwrap(request.path.split(separator: "/").dropFirst().first.flatMap { Int($0) })
        let json = """
            {"perfume":{"id":\(id),"name":"Perfume \(id)","brand":"Byredo","brandID":7},
            "topNotes":["Бергамот"],"middleNotes":[],"baseNotes":[],"notesLanguage":"ru",
            "topNoteItems":[{"key":"bergamot","name":"Bergamot","language":"en"}]}
            """
        return try JSONDecoder().decode(Response.self, from: Data(json.utf8))
    }
}
