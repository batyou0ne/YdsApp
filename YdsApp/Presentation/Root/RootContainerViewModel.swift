import Combine
import Foundation

@MainActor
public final class RootContainerViewModel: ObservableObject {
    @Published public private(set) var state: RootContainerViewState

    private let userStudyRepository: any UserStudyRepository

    public init(
        container: AppDependencyContainer,
        initialState: RootContainerViewState = RootContainerViewState()
    ) {
        self.state = initialState
        self.userStudyRepository = container.userStudyRepository
    }

    public func onEvent(_ event: RootContainerUiEvent) {
        switch event {
        case .onAppear:
            Task { await loadProfile() }

        case .selectTab(let tab):
            state = RootContainerViewState(
                hasCompletedOnboarding: state.hasCompletedOnboarding,
                selectedTab: tab,
                isCheckingInitialProfile: state.isCheckingInitialProfile
            )

        case .onboardingCompleted:
            state = RootContainerViewState(hasCompletedOnboarding: true, selectedTab: .dashboard, isCheckingInitialProfile: false)

        case .onboardingResetRequested:
            state = RootContainerViewState(hasCompletedOnboarding: false, selectedTab: .dashboard, isCheckingInitialProfile: false)
        }
    }

    public func loadProfile() async {
        let profile = await userStudyRepository.getUserProfile()
        state = RootContainerViewState(
            hasCompletedOnboarding: profile.hasCompletedOnboarding,
            selectedTab: state.selectedTab,
            isCheckingInitialProfile: false
        )
    }
}
