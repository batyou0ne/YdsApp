import SwiftUI

extension AppMainTab: FloatingNavTab {
    public var id: String { rawValue }

    public var navTitleTr: String {
        switch self {
        case .dashboard: return "Pano"
        case .sentenceXRay: return "Röntgen"
        case .vocab3D: return "Kelime"
        case .microSprint: return "Sprint"
        case .mistakeVault: return "Hatalar"
        }
    }

    public var navFilledIcon: String { iconSystemName }

    public var navOutlineIcon: String {
        switch self {
        case .dashboard: return "gauge.with.dots.needle.33percent"
        case .sentenceXRay: return "waveform.path.ecg.rectangle"
        case .vocab3D: return "cube.transparent"
        case .microSprint: return "bolt.badge.clock"
        case .mistakeVault: return "tray.full"
        }
    }
}

/// Uygulama ana kabuğu: Onboarding kapısı → 5 gerçek özellik sekmesi (yüzen Glow navigasyonu).
public struct RootContainerView: View {
    @StateObject private var rootViewModel: RootContainerViewModel
    @StateObject private var onboardingViewModel: OnboardingViewModel
    @StateObject private var dashboardViewModel: DashboardViewModel
    @StateObject private var sentenceXRayViewModel: SentenceXRayViewModel
    @StateObject private var vocab3DViewModel: Vocab3DViewModel
    @StateObject private var microSprintViewModel: MicroSprintViewModel
    @StateObject private var mistakeVaultViewModel: MistakeVaultViewModel
    private let container: AppDependencyContainer

    public init(container: AppDependencyContainer) {
        self.container = container
        _rootViewModel = StateObject(wrappedValue: RootContainerViewModel(container: container))
        _onboardingViewModel = StateObject(wrappedValue: OnboardingViewModel(container: container))
        _dashboardViewModel = StateObject(wrappedValue: DashboardViewModel(container: container))
        _sentenceXRayViewModel = StateObject(wrappedValue: SentenceXRayViewModel(container: container))
        _vocab3DViewModel = StateObject(wrappedValue: Vocab3DViewModel(container: container))
        _microSprintViewModel = StateObject(wrappedValue: MicroSprintViewModel(container: container))
        _mistakeVaultViewModel = StateObject(wrappedValue: MistakeVaultViewModel(container: container))
    }

    public var body: some View {
        let rootState = rootViewModel.state

        Group {
            if rootState.isCheckingInitialProfile {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(AppTheme.Colors.appBackground)
            } else if rootState.hasCompletedOnboarding {
                mainShell(rootState: rootState)
            } else {
                OnboardingScreen(viewModel: onboardingViewModel)
            }
        }
        .preferredColorScheme(.light)
        .onAppear { rootViewModel.onEvent(.onAppear) }
        .onChange(of: onboardingViewModel.state.isCompleted) { _, isCompleted in
            if isCompleted {
                rootViewModel.onEvent(.onboardingCompleted)
                dashboardViewModel.onEvent(.onAppear)
            }
        }
        .onChange(of: dashboardViewModel.state.profile.hasCompletedOnboarding) { _, completed in
            if !completed && rootState.hasCompletedOnboarding && !rootState.isCheckingInitialProfile {
                rootViewModel.onEvent(.onboardingResetRequested)
            }
        }
        .onChange(of: dashboardViewModel.state.requestedNavigationTab) { _, targetTab in
            guard let targetTab else { return }
            rootViewModel.onEvent(.selectTab(targetTab))
            dashboardViewModel.onEvent(.clearNavigationRequest)
        }
    }

    private func mainShell(rootState: RootContainerViewState) -> some View {
        ZStack(alignment: .bottom) {
            Group {
                switch rootState.selectedTab {
                case .dashboard:
                    DashboardScreen(viewModel: dashboardViewModel, container: container)
                case .sentenceXRay:
                    SentenceXRayScreen(viewModel: sentenceXRayViewModel)
                case .vocab3D:
                    Vocab3DScreen(viewModel: vocab3DViewModel)
                case .microSprint:
                    MicroSprintScreen(viewModel: microSprintViewModel)
                case .mistakeVault:
                    MistakeVaultScreen(viewModel: mistakeVaultViewModel)
                }
            }
            .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 84) }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            FloatingBottomNav(selectedTab: Binding(
                get: { rootState.selectedTab },
                set: { rootViewModel.onEvent(.selectTab($0)) }
            ))
        }
    }
}
