import SwiftUI

/// Stratejik Paywall Görünümü (Hem Onboarding Adım 5 hem de Freemium Kilit Sheet'i için)
public struct StrategicPaywallSheetView: View {
    public let reasonMessageTr: String
    public let currentScoreText: String
    public let targetScoreText: String
    public let selectedTier: SubscriptionTier
    public let onSelectTier: (SubscriptionTier) -> Void
    public let onActivatePro: (SubscriptionTier) -> Void
    public let onContinueFree: () -> Void

    public init(
        reasonMessageTr: String,
        currentScoreText: String,
        targetScoreText: String,
        selectedTier: SubscriptionTier,
        onSelectTier: @escaping (SubscriptionTier) -> Void,
        onActivatePro: @escaping (SubscriptionTier) -> Void,
        onContinueFree: @escaping () -> Void
    ) {
        self.reasonMessageTr = reasonMessageTr
        self.currentScoreText = currentScoreText
        self.targetScoreText = targetScoreText
        self.selectedTier = selectedTier
        self.onSelectTier = onSelectTier
        self.onActivatePro = onActivatePro
        self.onContinueFree = onContinueFree
    }

    /// Hedef zaten geçildiyse "82.50 → 70.00" gibi geriye giden ok gösterme
    private var isAboveTarget: Bool {
        guard let current = Double(currentScoreText), let target = Double(targetScoreText) else { return false }
        return target <= current
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("YÖKDİL Pro")
                        .font(AppTheme.Typography.label)
                        .foregroundStyle(AppTheme.textSecondary)

                    Text(isAboveTarget ? currentScoreText : "\(currentScoreText) → \(targetScoreText)")
                        .font(.system(size: 32, weight: .regular, design: .serif).monospacedDigit())
                        .foregroundStyle(AppTheme.textPrimary)

                    Text(reasonMessageTr)
                        .font(AppTheme.Typography.bodyMedium)
                        .foregroundStyle(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 16) {
                    featureRow(
                        icon: "checklist.checked",
                        title: "Günlük planın 14 adımı",
                        subtitle: "Ücretsiz planda ilk 7 adım açık; Pro'da hepsi"
                    )
                    featureRow(
                        icon: "waveform.path.ecg.rectangle",
                        title: "Sınırsız Cümle Röntgeni",
                        subtitle: "Ücretsiz planda günde 1 cümle"
                    )
                    featureRow(
                        icon: "eye",
                        title: "Çeldirici koçunun tamamı",
                        subtitle: "Düştüğün tuzak ve doğru şıkkı bulduran kural"
                    )
                    featureRow(
                        icon: "slider.horizontal.3",
                        title: "Sağlık, Fen ve Sosyal alan kitapçıkları",
                        subtitle: "Üç alanın kelime paketleri ve deneme soruları"
                    )
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.surfaceCard)
                .overlay(RoundedRectangle(cornerRadius: AppTheme.Radius.card).stroke(AppTheme.borderSubtle, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))

                VStack(spacing: 12) {
                    planOptionCard(
                        tier: .proAnnual,
                        title: "Yıllık",
                        priceText: "₺149,90 / ay · yıllık ödenir",
                        badge: "%50 daha ucuz"
                    )

                    planOptionCard(
                        tier: .proMonthly,
                        title: "Aylık",
                        priceText: "₺299,90 / ay · istediğin an iptal",
                        badge: "Esnek"
                    )
                }

                Button {
                    onActivatePro(selectedTier.isPro ? selectedTier : .proAnnual)
                } label: {
                    Text("Pro'ya geç")
                        .font(AppTheme.Typography.bodyLarge)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(AppTheme.Colors.primary500)
                        .foregroundStyle(AppTheme.Colors.textOnPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)

                Button {
                    onContinueFree()
                } label: {
                    Text("Ücretsiz planla devam et")
                        .font(AppTheme.Typography.label)
                        .foregroundStyle(AppTheme.textSecondary)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
            }
            .padding(20)
        }
        .background(AppTheme.backgroundDark.ignoresSafeArea())
    }

    private func featureRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(AppTheme.textMuted)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }

    private func planOptionCard(
        tier: SubscriptionTier,
        title: String,
        priceText: String,
        badge: String
    ) -> some View {
        let isSelected = selectedTier == tier
        return Button {
            onSelectTier(tier)
        } label: {
            HStack {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? AppTheme.textPrimary : AppTheme.textSecondary)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(priceText)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer()

                Text(badge)
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.textMuted)
            }
            .padding(16)
            .background(AppTheme.surfaceCard)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? AppTheme.Colors.primary500 : Color.clear, lineWidth: isSelected ? 1.5 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}
