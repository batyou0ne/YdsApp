import SwiftUI

/// Sekme ekranlarının ortak başlığı: New York serif başlık, tek satırlık açıklama,
/// sağda sade tahmini puan (kutu ya da renk yok). Pano başlığıyla aynı ritim.
public struct ScreenHeader: View {
    public let title: String
    public let subtitle: String
    public let scoreText: String
    public let scoreNote: String?

    public init(title: String, subtitle: String, scoreText: String, scoreNote: String? = nil) {
        self.title = title
        self.subtitle = subtitle
        self.scoreText = scoreText
        self.scoreNote = scoreNote
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(AppTheme.Typography.display)
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(subtitle)
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text(scoreText)
                    .font(.system(size: 20, weight: .regular, design: .serif).monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
                    .numericChange(scoreText)
                Text(scoreNote ?? "tahmini puan")
                    .font(AppTheme.Typography.meta)
                    .foregroundStyle(AppTheme.textMuted)
            }
            .accessibilityElement(children: .combine)
        }
    }
}
