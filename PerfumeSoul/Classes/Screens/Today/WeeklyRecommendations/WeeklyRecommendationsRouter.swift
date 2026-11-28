import UIKit

protocol WeeklyRecommendationsRouter {
    @MainActor
    func showPerfumeDetailsScreen(perfume: Perfume)
}

final class WeeklyRecommendationsRouterImpl {
    private weak var navigationController: UINavigationController?
    private let imageLoader: PerfumeImageLoader
    private let requestManager: RequestManager

    init(
        navigationController: UINavigationController?,
        requestManager: RequestManager,
        imageLoader: PerfumeImageLoader
    ) {
        self.navigationController = navigationController
        self.requestManager = requestManager
        self.imageLoader = imageLoader
    }
}

extension WeeklyRecommendationsRouterImpl: WeeklyRecommendationsRouter {
    @MainActor func showPerfumeDetailsScreen(perfume: Perfume) {
        navigationController?.pushViewController(
            PerfumeDetailsModule.build(
                perfume: perfume,
                requestManager: requestManager,
                imageLoader: imageLoader
            ),
            animated: true
        )
    }
}
