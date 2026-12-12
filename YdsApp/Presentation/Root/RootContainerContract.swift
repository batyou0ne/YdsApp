import Foundation

/// Ana kabuk durumu (Immutable ViewState): Onboarding kapısı + seçili sekme
public struct RootContainerViewState: Equatable, Sendable {
    public let hasCompletedOnboarding: Bool
    public let selectedTab: AppMainTab
    public let isCheckingInitialProfile: Bool

    public init(
        hasCompletedOnboarding: Bool = false,
        selectedTab: AppMainTab = .dashboard,
        isCheckingInitialProfile: Bool = true
    ) {
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.selectedTab = selectedTab
        self.isCheckingInitialProfile = isCheckingInitialProfile
    }
}

/// Ana kabuk kullanıcı niyetleri (UDF UiEvent)
public enum RootContainerUiEvent: Sendable, Equatable {
    case onAppear
    case selectTab(AppMainTab)
    case onboardingCompleted
    case onboardingResetRequested
}
