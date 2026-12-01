import Foundation

protocol PersonalRecommendationIDsStorage {
    func loadPerfumeIDs() -> [Int]
    func savePerfumeIDs(_ perfumeIDs: [Int])
    func clear()
}

final class PersonalRecommendationIDsStorageImpl {
    private let userDefaults: UserDefaults
    private let key = "personalPerfume.topIDs"

    init(userDefaults: UserDefaults) { self.userDefaults = userDefaults }
}

extension PersonalRecommendationIDsStorageImpl: PersonalRecommendationIDsStorage {
    func loadPerfumeIDs() -> [Int] { userDefaults.array(forKey: key) as? [Int] ?? [] }
    func savePerfumeIDs(_ perfumeIDs: [Int]) { userDefaults.set(perfumeIDs, forKey: key) }
    func clear() { userDefaults.removeObject(forKey: key) }
}
