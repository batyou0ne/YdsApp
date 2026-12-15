import SwiftUI

/// Tahmini YÖKDİL puanı göstergesi: ekranın tek zengin öğesi.
/// Yay puanı, koyu çentik hedefi gösterir; sağdaki üç satır başlangıç, hedef ve kalan farkı.
public struct ScoreGaugeView: View {
    public let headerText: String
    public let streakDays: Int
    public let currentScoreText: String
    public let todayDeltaText: String
    public let isTodayPositive: Bool
    public let sinceBaselineText: String
    public let targetScoreText: String
    public let neededScoreText: String
    public let gaugeFraction: Double
    public let targetFraction: Double

    public init(
        headerText: String,
        streakDays: Int,
        currentScoreText: String,
        todayDeltaText: String,
        isTodayPositive: Bool,
        sinceBaselineText: String,
        targetScoreText: String,
        neededScoreText: String,
        gaugeFraction: Double,
        targetFraction: Double
    ) {
        self.headerText = headerText
        self.streakDays = streakDays
        self.currentScoreText = currentScoreText
        self.todayDeltaText = todayDeltaText
        self.isTodayPositive = isTodayPositive
        self.sinceBaselineText = sinceBaselineText
        self.targetScoreText = targetScoreText
        self.neededScoreText = neededScoreText
        self.gaugeFraction = gaugeFraction
        self.targetFraction = targetFraction
    }

    /// Yay saat 6 yönünden başlar, alttaki %24'lük boşluk kapalı kalır
    private static let arcStart = 0.12
    private static let arcSpan = 0.76

    public var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text(headerText)
                    .font(AppTheme.Typography.label)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Text("\(streakDays) gün seri")
                    .font(AppTheme.Typography.meta)
                    .foregroundStyle(AppTheme.textMuted)
            }

            HStack(spacing: 20) {
                gauge
                    .frame(width: 148, height: 148)

                VStack(spacing: 12) {
                    figureRow("Başlangıçtan beri", sinceBaselineText)
                    Rectangle().fill(AppTheme.borderSubtle).frame(height: 1)
                    figureRow("Hedef", targetScoreText)
                    figureRow("Kalan", neededScoreText)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(20)
        .background(AppTheme.surfaceCard)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.card)
                .stroke(AppTheme.borderSubtle, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
    }

    private var gauge: some View {
        let fill = Self.arcStart + Self.arcSpan * min(max(gaugeFraction, 0), 1)
        let target = Self.arcStart + Self.arcSpan * min(max(targetFraction, 0), 1)
        return ZStack {
            Circle()
                .trim(from: Self.arcStart, to: Self.arcStart + Self.arcSpan)
                .stroke(AppTheme.Colors.muted, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(90))

            Circle()
                .trim(from: Self.arcStart, to: fill)
                .stroke(AppTheme.Colors.primary500, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(90))
                .animation(AppTheme.standardAnimation, value: gaugeFraction)

            // Hedef çentiği: yayın üstünden geçen ince koyu çizgi
            Circle()
                .trim(from: target - 0.004, to: target + 0.004)
                .stroke(AppTheme.Colors.neutral900, style: StrokeStyle(lineWidth: 18, lineCap: .butt))
                .rotationEffect(.degrees(90))

            VStack(spacing: 4) {
                Text("Tahmini puan")
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                Text(currentScoreText)
                    .font(.system(size: 36, weight: .regular, design: .serif).monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
                    .numericChange(currentScoreText)
                Text(todayDeltaText)
                    .font(AppTheme.Typography.meta)
                    .foregroundStyle(isTodayPositive ? AppTheme.Colors.success : AppTheme.textMuted)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tahmini puan \(currentScoreText), hedef \(targetScoreText)")
    }

    private func figureRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(AppTheme.Typography.caption)
                .foregroundStyle(AppTheme.textSecondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 15, weight: .medium).monospacedDigit())
                .foregroundStyle(AppTheme.textPrimary)
        }
    }
}

/// Soru tipi karnesi: kazanılabilecek puana göre sıralı liste, ince çubuklar.
/// Vurgu rengi yalnızca en zayıf iki soru tipinde; diğerleri nötr.
public struct ScoreReportCardView: View {
    public let reportCard: ScoreReportCard

    public init(reportCard: ScoreReportCard) {
        self.reportCard = reportCard
    }

    public var body: some View {
        let records = reportCard.recordsRankedByPotentialGain
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Soru tipi karnesi")
                        .font(AppTheme.Typography.titleMedium)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("80 soru · her soru 1.25 puan")
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Text("Olası kazanç")
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.textMuted)
            }
            .padding(.bottom, 8)

            ForEach(Array(records.enumerated()), id: \.element.id) { index, record in
                if index > 0 {
                    Rectangle().fill(AppTheme.borderSubtle).frame(height: 1)
                }
                row(record, isFocus: reportCard.topWeakCategories.contains(record.category))
            }
        }
        .padding(20)
        .background(AppTheme.surfaceCard)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.card)
                .stroke(AppTheme.borderSubtle, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
    }

    private func row(_ record: CategoryMasteryRecord, isFocus: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: record.category.iconName)
                    .font(.system(size: 15))
                    .foregroundStyle(AppTheme.textMuted)
                    .frame(width: 20)
                Text(record.category.titleTr)
                    .font(AppTheme.Typography.bodyMedium.weight(.medium))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text(String(format: "+%.2f", record.potentialScoreGain))
                    .font(.system(size: 14, weight: .medium).monospacedDigit())
                    .foregroundStyle(isFocus ? AppTheme.Colors.primary700 : AppTheme.textSecondary)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(AppTheme.Colors.muted)
                    Capsule()
                        .fill(isFocus ? AppTheme.Colors.primary500 : AppTheme.Colors.neutral500.opacity(0.45))
                        .frame(width: max(4, geo.size.width * record.currentMasteryRatio))
                }
            }
            .frame(height: 4)
            .padding(.leading, 30)

            Text("%\(record.masteryPercentageInt) ustalık · \(record.category.examQuestionCount) soru · \(String(format: "%.2f", record.category.maxScorePoints)) puan")
                .font(AppTheme.Typography.meta)
                .foregroundStyle(AppTheme.textMuted)
                .padding(.leading, 30)

            if isFocus {
                Text(record.diagnosticNoteTr)
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 30)
            }
        }
        .padding(.vertical, 12)
    }
}
