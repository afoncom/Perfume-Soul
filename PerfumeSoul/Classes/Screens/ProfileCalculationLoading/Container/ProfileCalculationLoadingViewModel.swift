//
//  ProfileCalculationLoadingViewModel.swift
//  PerfumeSoul
//

import Foundation
import Observation

enum ProfileCalculationLoadingStage: Int, CaseIterable {
    case birthData
    case natalChart
    case saveProfile
}

enum ProfileCalculationLoadingFailure {
    case offline
    case invalidBirthData
    case failed
}

@Observable final class ProfileCalculationLoadingViewModel {
    var hasStartedLoading = false
    var retryAttempt = 0
    var progress = 0.0
    var activeStage: ProfileCalculationLoadingStage = .birthData
    var failure: ProfileCalculationLoadingFailure?

    var progressText: String {
        progress.formatted(.percent.precision(.fractionLength(0)))
    }

    func isStageComplete(_ stage: ProfileCalculationLoadingStage) -> Bool {
        progress >= 1 || stage.rawValue < activeStage.rawValue
    }

    func isStageActive(_ stage: ProfileCalculationLoadingStage) -> Bool {
        stage == activeStage && !isStageComplete(stage)
    }
}

extension ProfileCalculationLoadingViewModel {
    func stageTitle(for stage: ProfileCalculationLoadingStage) -> String {
        switch stage {
        case .birthData:
            L10n.CalculationLoading.stageBirthDataTitle
        case .natalChart:
            L10n.CalculationLoading.stageNatalChartTitle
        case .saveProfile:
            L10n.CalculationLoading.stageSaveProfileTitle
        }
    }

    func stageSubtitle(for stage: ProfileCalculationLoadingStage, isComplete: Bool) -> String {
        switch stage {
        case .birthData:
            isComplete
                ? L10n.CalculationLoading.stageBirthDataComplete
                : L10n.CalculationLoading.stageBirthDataActive
        case .natalChart:
            isComplete
                ? L10n.CalculationLoading.stageNatalChartComplete
                : L10n.CalculationLoading.stageNatalChartActive
        case .saveProfile:
            isComplete
                ? L10n.CalculationLoading.stageSaveProfileComplete
                : L10n.CalculationLoading.stageSaveProfileActive
        }
    }

    func failureTitle(_ failure: ProfileCalculationLoadingFailure) -> String {
        switch failure {
        case .offline:
            L10n.CalculationLoading.offlineTitle
        case .invalidBirthData:
            L10n.CalculationLoading.invalidBirthDataTitle
        case .failed:
            L10n.CalculationLoading.failedTitle
        }
    }

    func failureMessage(_ failure: ProfileCalculationLoadingFailure) -> String {
        switch failure {
        case .offline:
            L10n.CalculationLoading.offlineMessage
        case .invalidBirthData:
            L10n.CalculationLoading.invalidBirthDataMessage
        case .failed:
            L10n.CalculationLoading.failedMessage
        }
    }
}
