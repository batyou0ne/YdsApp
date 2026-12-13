import SwiftUI

/// "Neden Yanlış Yaptım?" Çeldirici Koçu Kartı & Sheet Bileşeni
/// PEDAGOJİK KURAL: Kullanıcı yanlış yaptığında ASLA sadece doğru şık harfi ve ham çeviri gösterilmez!
/// FREEMIUM KURALI: `isDetailsBlurred == true` ise `praiseTextTr` açık, `trapReasonTr` ve `winningRuleTr` `.blur(radius: 6)` ile kilitlidir.
public struct DistractorCoachSheetView: View {
    public let selectedWrongOption: QuestionOption
    public let correctOption: QuestionOption?
    public let category: QuestionCategory
    public let isDetailsBlurred: Bool
    public let onUnlockProCoach: () -> Void
    public let onContinueNextQuestion: () -> Void

    public init(
        selectedWrongOption: QuestionOption,
        correctOption: QuestionOption?,
        category: QuestionCategory,
        isDetailsBlurred: Bool,
        onUnlockProCoach: @escaping () -> Void,
        onContinueNextQuestion: @escaping () -> Void
    ) {
        self.selectedWrongOption = selectedWrongOption
        self.correctOption = correctOption
        self.category = category
        self.isDetailsBlurred = isDetailsBlurred
        self.onUnlockProCoach = onUnlockProCoach
        self.onContinueNextQuestion = onContinueNextQuestion
    }

    public var body: some View {
        let feedback = selectedWrongOption.distractorCoachFeedback

        VStack(alignment: .leading, spacing: 16) {
            // 1. Başlık ve Hata Kumbarası Kayıt Rozeti
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Çeldirici koçu")
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text(category.titleTr)
                        .font(.headline.weight(.medium))
                        .foregroundStyle(AppTheme.textPrimary)
                }

                Spacer()
            }

            // 2. Seçilen Yanlış Şık <-> Doğru Şık Karşılaştırma Çubuğu
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Senin cevabın \(selectedWrongOption.id)")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(AppTheme.coralConjunction)
                    Text(selectedWrongOption.text)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(2)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.coralConjunction.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                if let correct = correctOption {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Doğru cevap \(correct.id)")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(AppTheme.emeraldSuccess)
                        Text(correct.text)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.textPrimary)
                            .lineLimit(2)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.emeraldSuccess.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }

            // 3. Neyi doğru yakaladın (praiseTextTr - Herkese Açık)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Label("Neyi doğru yakaladın", systemImage: "checkmark.circle")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.emeraldSuccess)
                    Spacer()
                }

                Text(feedback.praiseTextTr)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.emeraldSuccess.opacity(0.10))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(AppTheme.emeraldSuccess.opacity(0.35), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))

            // 4. Düştüğün tuzak (trapReasonTr) ve kural (winningRuleTr)
            // Free kullanıcıda .blur(radius: 6) ve üzerinde Pro Kilit Butonu yer alır!
            ZStack {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Düştüğün tuzak", systemImage: "exclamationmark.triangle")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.coralConjunction)

                        Text(feedback.trapReasonTr)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textPrimary)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.coralConjunction.opacity(0.10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(AppTheme.coralConjunction.opacity(0.35), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 6) {
                        Label("Doğru şıkkı bulduran kural", systemImage: "scope")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.amberMainVerb)

                        Text(feedback.winningRuleTr)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.textPrimary)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.amberMainVerb.opacity(0.12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(AppTheme.amberMainVerb.opacity(0.40), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .blur(radius: isDetailsBlurred ? 6 : 0)

                if isDetailsBlurred {
                    VStack(spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: "lock")
                                .foregroundStyle(AppTheme.textSecondary)
                            Text("Tuzak açıklaması Pro'da")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(AppTheme.textSecondary)
                        }

                        Text("Neden bu çeldiriciye düştüğünü ve 5 saniyelik şık eleme kuralını net gör.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textPrimary)
                            .multilineTextAlignment(.center)

                        Button {
                            onUnlockProCoach()
                        } label: {
                            Text("Pro'ya geç")
                                .font(AppTheme.Typography.label)
                                .padding(.horizontal, 16)
                                .frame(height: 36)
                                .background(AppTheme.Colors.primary500)
                                .foregroundStyle(AppTheme.Colors.textOnPrimary)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(16)
                    .background(AppTheme.Colors.surface.opacity(0.94))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(AppTheme.borderSubtle, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .glowShadow(AppTheme.Shadows.float)
                }
            }

            // 5. Hata Kumbarası Kayıt Bildirimi
            HStack(spacing: 8) {
                Image(systemName: "tray.and.arrow.down")
                    .font(.system(size: 14))
                Text("Bu soru hata kumbarana eklendi; tekrar sorulacak")
                    .font(AppTheme.Typography.caption)
                Spacer(minLength: 0)
            }
            .foregroundStyle(AppTheme.textSecondary)

            // 6. Sıradaki Soruya Geç Aksiyonu
            Button {
                onContinueNextQuestion()
            } label: {
                Text("Sıradaki soru")
                    .font(AppTheme.Typography.bodyLarge)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(AppTheme.Colors.primary500)
                    .foregroundStyle(AppTheme.Colors.textOnPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .background(AppTheme.surfaceCard)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.card)
                .stroke(AppTheme.borderSubtle, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
    }
}

struct DistractorCoachSheetView_Previews: PreviewProvider {
    static var previews: some View {
        let sampleQuestion = SprintQuestionSeedData.translationHuntQuestions[0]
        DistractorCoachSheetView(
            selectedWrongOption: sampleQuestion.options[0],
            correctOption: sampleQuestion.correctOption,
            category: sampleQuestion.category,
            isDetailsBlurred: true,
            onUnlockProCoach: {},
            onContinueNextQuestion: {}
        )
        .padding()
        .background(AppTheme.backgroundDark)
    }
}
