import SwiftUI

public enum OptionTileState {
    case normal
    case selected
    case correct
    case wrong
}

/// Soru A–E seçeneği. Harf, optik formdaki cevap balonu gibi çizilir:
/// boşken ince halka, işaretlenince mürekkeple doldurulmuş daire; değerlendirmede doğru yeşil, yanlış kırmızı.
public struct QuestionOptionTile: View {
    public let optionLetter: String
    public let optionText: String
    public let tileState: OptionTileState
    public let action: () -> Void

    public init(
        optionLetter: String,
        optionText: String,
        tileState: OptionTileState = .normal,
        action: @escaping () -> Void
    ) {
        self.optionLetter = optionLetter
        self.optionText = optionText
        self.tileState = tileState
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 12) {
                bubble

                Text(optionText)
                    .font(AppTheme.Typography.bodyMedium)
                    .foregroundStyle(AppTheme.textPrimary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 4)
            }
            .padding(12)
            .background(tileBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(tileBorder, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .contentShape(RoundedRectangle(cornerRadius: 12))
            .animation(AppTheme.quickAnimation, value: tileState)
        }
        .bouncyPressEffect()
        .accessibilityLabel("\(optionLetter) şıkkı: \(optionText)")
        .accessibilityValue(accessibilityStateText)
        .accessibilityAddTraits(tileState == .selected ? .isSelected : [])
    }

    private var bubble: some View {
        ZStack {
            Circle().fill(bubbleFill)
            Circle().stroke(bubbleStroke, lineWidth: 1)
            Text(optionLetter)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(tileState == .normal ? AppTheme.textSecondary : Color.white)
        }
        .frame(width: 28, height: 28)
    }

    private var bubbleFill: Color {
        switch tileState {
        case .normal: return .clear
        case .selected: return AppTheme.Colors.neutral900
        case .correct: return AppTheme.Colors.success
        case .wrong: return AppTheme.Colors.error
        }
    }

    private var bubbleStroke: Color {
        switch tileState {
        case .normal: return AppTheme.Colors.neutral500.opacity(0.6)
        default: return bubbleFill
        }
    }

    private var tileBackground: Color {
        switch tileState {
        case .normal, .selected: return AppTheme.Colors.surface
        case .correct: return AppTheme.Colors.success.opacity(0.06)
        case .wrong: return AppTheme.Colors.error.opacity(0.06)
        }
    }

    private var tileBorder: Color {
        switch tileState {
        case .normal: return AppTheme.borderSubtle
        case .selected: return AppTheme.Colors.neutral900.opacity(0.35)
        case .correct: return AppTheme.Colors.success.opacity(0.5)
        case .wrong: return AppTheme.Colors.error.opacity(0.5)
        }
    }

    private var accessibilityStateText: String {
        switch tileState {
        case .normal: return ""
        case .selected: return "işaretli"
        case .correct: return "doğru cevap"
        case .wrong: return "yanlış"
        }
    }
}
