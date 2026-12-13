import SwiftUI

public enum GlowNavTab: Int, CaseIterable, Identifiable, Sendable {
    case home = 0
    case lessons = 1
    case practice = 2
    case vocabulary = 3
    case profile = 4

    public var id: Int { rawValue }

    public var titleTr: String {
        switch self {
        case .home:
            return "Ana Sayfa"
        case .lessons:
            return "Dersler"
        case .practice:
            return "Pratik"
        case .vocabulary:
            return "Kelimeler"
        case .profile:
            return "Profil"
        }
    }

    public var iconSystemName: String {
        switch self {
        case .home:
            return "house.fill"
        case .lessons:
            return "book.closed.fill"
        case .practice:
            return "bolt.badge.clock.fill"
        case .vocabulary:
            return "heart.fill"
        case .profile:
            return "person.crop.circle.fill"
        }
    }

    public var outlineIconName: String {
        switch self {
        case .home:
            return "house"
        case .lessons:
            return "book.closed"
        case .practice:
            return "bolt.badge.clock"
        case .vocabulary:
            return "heart"
        case .profile:
            return "person.crop.circle"
        }
    }
}

/// Yüzen navigasyon barında gösterilebilecek sekme tipi
public protocol FloatingNavTab: CaseIterable, Hashable, Identifiable where AllCases: RandomAccessCollection {
    var navTitleTr: String { get }
    var navFilledIcon: String { get }
    var navOutlineIcon: String { get }
}

extension GlowNavTab: FloatingNavTab {
    public var navTitleTr: String { titleTr }
    public var navFilledIcon: String { iconSystemName }
    public var navOutlineIcon: String { outlineIconName }
}

/// Ekranın altından 12–16px yukarıda yüzen, tam pill, beyaz, yumuşak gölgeli, seçilince genişleyen pill navigasyon barı
public struct FloatingBottomNav<Tab: FloatingNavTab>: View {
    @Binding public var selectedTab: Tab

    public init(selectedTab: Binding<Tab>) {
        self._selectedTab = selectedTab
    }

    public var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(Tab.allCases)) { tab in
                let isSelected = selectedTab == tab
                Button {
                    withAnimation(AppTheme.pillTransitionAnimation) {
                        selectedTab = tab
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: tab.navOutlineIcon)
                            .font(.system(size: 18, weight: .regular))
                            .frame(width: 22)
                        if isSelected {
                            Text(tab.navTitleTr)
                                .font(AppTheme.Typography.label)
                                .lineLimit(1)
                                .fixedSize()
                                .transition(.opacity)
                        }
                    }
                    .foregroundStyle(isSelected ? AppTheme.Colors.neutral900 : AppTheme.Colors.neutral500)
                    .padding(.horizontal, isSelected ? 16 : 12)
                    .frame(height: 44)
                    .frame(maxWidth: isSelected ? nil : .infinity)
                    .background(
                        Capsule()
                            .fill(isSelected ? AppTheme.Colors.muted : Color.clear)
                    )
                    .contentShape(Capsule())
                }
                .bouncyPressEffect()
                .accessibilityLabel(tab.navTitleTr)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 60)
        .background(AppTheme.Colors.surface)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(AppTheme.borderSubtle, lineWidth: 1))
        .glowShadow(AppTheme.Shadows.float)
        .padding(.horizontal, AppTheme.Spacing.base)
        .padding(.bottom, 12)
    }
}
