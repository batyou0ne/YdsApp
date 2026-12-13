import SwiftUI

/// Hata Kumbarası (Mistake Vault) Ekranı
/// Yanlış yapılan her soruyu `grammarRuleTag` ve `QuestionCategory` ile kaydeder,
/// Çeldirici Koçu notlarını gösterir ve kullanıcıya "+0.25 puanlık tekrar testi" sunar.
public struct MistakeVaultScreen: View {
    @ObservedObject private var viewModel: MistakeVaultViewModel

    public init(viewModel: MistakeVaultViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let state = viewModel.state
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerSection(state: state)

                recoverableScoreBanner(state: state)

                categoryAndResolutionFilterBar(state: state)

                if let activeQuestion = state.activePracticeQuestion {
                    practiceReviewModalCard(state: state, question: activeQuestion)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                if state.filteredMistakes.isEmpty {
                    emptyVaultStateCard(state: state)
                } else {
                    VStack(spacing: 16) {
                        ForEach(state.filteredMistakes) { item in
                            mistakeVaultCard(state: state, item: item)
                        }
                    }
                }
            }
            .padding(20)
            .animation(AppTheme.standardAnimation, value: state.activePracticeQuestion?.id)
        }
        .background(AppTheme.backgroundDark.ignoresSafeArea())
        .onAppear {
            viewModel.onEvent(.onAppear)
        }
        .sheet(
            isPresented: Binding(
                get: { state.isPaywallPresented },
                set: { if !$0 { viewModel.onEvent(.dismissPaywall) } }
            )
        ) {
            StrategicPaywallSheetView(
                reasonMessageTr: "Hata Kumbarasındaki tüm sınav tuzaklarını (trapReason) ve 5 saniyelik şık eleme kurallarını (winningRule) bulanıklık olmadan açmak için YÖKDİL Pro'ya geç.",
                currentScoreText: state.formattedCurrentScore,
                targetScoreText: state.formattedTargetScore,
                selectedTier: .proAnnual,
                onSelectTier: { _ in },
                onActivatePro: { tier in
                    viewModel.onEvent(.upgradeSubscription(tier))
                },
                onContinueFree: {
                    viewModel.onEvent(.dismissPaywall)
                }
            )
        }
    }

    // MARK: - 1. Üst Başlık ve Canlı Puan

    private func headerSection(state: MistakeVaultViewState) -> some View {
        ScreenHeader(
            title: "Hata kumbarası",
            subtitle: "Yanlış yaptığın ya da boş bıraktığın sorular tuzak etiketiyle burada; tekrar çözünce puanı geri alırsın",
            scoreText: state.formattedCurrentScore
        )
    }

    // MARK: - 2. Kurtarılabilir Puan Banner'ı

    private func recoverableScoreBanner(state: MistakeVaultViewState) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(state.recoverableScorePointsText)
                    .font(AppTheme.Typography.bodyMedium.weight(.medium))
                    .foregroundStyle(AppTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(state.unresolvedCount) açık hata · \(state.resolvedCount) çözüldü")
                    .font(AppTheme.Typography.meta)
                    .foregroundStyle(AppTheme.textMuted)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(AppTheme.surfaceCard)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.card)
                .stroke(AppTheme.borderSubtle, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
    }

    // MARK: - 3. Kategori ve "Sadece Çözülmemişler" Filtre Çubuğu

    private func categoryAndResolutionFilterBar(state: MistakeVaultViewState) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    categoryChip(
                        title: "Tümü \(state.allMistakes.count)",
                        isSelected: state.selectedCategoryFilter == nil,
                        action: { viewModel.onEvent(.selectCategoryFilter(nil)) }
                    )

                    ForEach(QuestionCategory.allCases, id: \.self) { category in
                        let count = state.allMistakes.filter { $0.category == category }.count
                        if count > 0 {
                            categoryChip(
                                title: "\(category.shortTitleTr) \(count)",
                                isSelected: state.selectedCategoryFilter == category,
                                action: { viewModel.onEvent(.selectCategoryFilter(category)) }
                            )
                        }
                    }
                }
            }

            HStack {
                Button {
                    viewModel.onEvent(.toggleUnresolvedFilter)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: state.showOnlyUnresolved ? "checkmark.square.fill" : "square")
                            .foregroundStyle(state.showOnlyUnresolved ? AppTheme.emeraldSuccess : AppTheme.textSecondary)
                        Text("Yalnızca çözülmemiş hatalar")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                }
                .buttonStyle(.plain)

                Spacer()
            }
        }
    }

    private func categoryChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(isSelected ? AppTheme.Colors.surface : AppTheme.Colors.muted)
                .foregroundStyle(isSelected ? AppTheme.textPrimary : AppTheme.textSecondary)
                .overlay(
                    Capsule()
                        .stroke(isSelected ? AppTheme.Colors.primary500 : Color.clear, lineWidth: 1)
                )
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - 4. Canlı Kurtarma Testi Mini Kartı (activePracticeQuestion)

    private func practiceReviewModalCard(state: MistakeVaultViewState, question: SprintQuestion) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                HStack(spacing: 6) {
                    Text("Kural tekrar testi · +0.25 puan")
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer()

                Button {
                    viewModel.onEvent(.closePracticeModal)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "xmark.circle.fill")
                        Text("Kapat")
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.textSecondary)
                }
                .buttonStyle(.plain)
            }

            Text(question.stemText)
                .font(.system(.subheadline, design: .serif).weight(.medium))
                .foregroundStyle(AppTheme.textPrimary)
                .lineSpacing(4)
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.backgroundDark.opacity(0.65))
                .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(spacing: 8) {
                ForEach(question.options) { option in
                    let isSelected = state.selectedPracticeOptionId == option.id
                    let isAnswered = state.selectedPracticeOptionId != nil
                    let isCorrect = option.id == question.correctOptionId

                    QuestionOptionTile(
                        optionLetter: option.id,
                        optionText: option.text,
                        tileState: isAnswered
                            ? (isCorrect ? .correct : (isSelected ? .wrong : .normal))
                            : .normal
                    ) {
                        viewModel.onEvent(.submitPracticeOption(option.id))
                    }
                    .disabled(isAnswered)
                }
            }

            if let feedbackBanner = state.practiceFeedbackBannerTr {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: state.isPracticeAnsweredCorrectly ? "checkmark.seal" : "exclamationmark.triangle")
                        .foregroundStyle(state.isPracticeAnsweredCorrectly ? AppTheme.emeraldSuccess : AppTheme.coralConjunction)
                    Text(feedbackBanner)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                }
                .padding(12)
                .background(
                    (state.isPracticeAnsweredCorrectly ? AppTheme.emeraldSuccess : AppTheme.coralConjunction)
                        .opacity(0.18)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(20)
        .background(AppTheme.surfaceElevated)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppTheme.amberMainVerb, lineWidth: 2)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - 5. Hata Kumbarası Kartları

    private func answerCompareCell(label: String, text: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(AppTheme.Typography.caption)
                .foregroundStyle(tint)
            Text(text)
                .font(AppTheme.Typography.caption.weight(.medium))
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(2)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.06))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(tint.opacity(0.25), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func mistakeVaultCard(state: MistakeVaultViewState, item: MistakeVaultItem) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.category.shortTitleTr)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text(item.grammarRuleTitleTr)
                        .font(AppTheme.Typography.titleMedium)
                        .foregroundStyle(AppTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Text(item.isResolved ? "Çözüldü" : "\(item.failedCount) kez")
                    .font(AppTheme.Typography.meta)
                    .foregroundStyle(item.isResolved ? AppTheme.Colors.success : AppTheme.textMuted)
            }

            Text(item.stemPreviewDisplay)
                .font(.system(size: 15, weight: .regular, design: .serif))
                .foregroundStyle(AppTheme.textSecondary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)

            // Senin cevabın ve doğru cevap
            HStack(alignment: .top, spacing: 8) {
                answerCompareCell(
                    label: item.isSkipped ? "Senin cevabın" : "Senin cevabın \(item.selectedWrongOptionId)",
                    text: item.isSkipped ? "Boş bıraktın" : item.selectedWrongOptionText,
                    tint: AppTheme.Colors.error
                )
                answerCompareCell(
                    label: "Doğru cevap \(item.correctOptionId)",
                    text: item.correctOptionText,
                    tint: AppTheme.Colors.success
                )
            }

            // Neyi doğru yakaladın (açık)
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.emeraldSuccess)
                Text(item.praiseTextTr)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textPrimary)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.emeraldSuccess.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            // Tuzak nedeni ve kural (Free kullanıcıda .blur(radius: 6))
            ZStack {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 13))
                            .foregroundStyle(AppTheme.coralConjunction)
                        Text(item.trapReasonTr)
                            .font(.caption)
                            .foregroundStyle(AppTheme.textPrimary)
                    }

                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "scope")
                            .font(.system(size: 13))
                            .foregroundStyle(AppTheme.amberMainVerb)
                        Text(item.winningRuleTr)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.amberMainVerb)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.backgroundDark.opacity(0.55))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .blur(radius: state.isDistractorBlurred ? 6 : 0)

                if state.isDistractorBlurred {
                    Button {
                        viewModel.onEvent(.openPaywall)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "lock")
                            Text("Tuzağı ve kuralı gör · Pro")
                                .font(.caption2.weight(.medium))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(AppTheme.Colors.primary500)
                        .foregroundStyle(Color.white)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            Button {
                viewModel.onEvent(.startMistakeReviewQuestion(item))
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: item.isResolved ? "arrow.clockwise" : "bolt.shield")
                    Text(
                        item.isResolved
                            ? "Bu kuralı tekrar çalış"
                            : "Bu kuralı test et · +0.25 puan"
                    )
                    .font(.caption.weight(.medium))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    item.isResolved
                        ? AnyShapeStyle(AppTheme.surfaceElevated)
                        : AnyShapeStyle(AppTheme.Colors.primary500)
                )
                .foregroundStyle(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(AppTheme.surfaceCard)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(
                    item.isResolved ? AppTheme.emeraldSuccess.opacity(0.40) : AppTheme.borderSubtle,
                    lineWidth: 1
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func emptyVaultStateCard(state: MistakeVaultViewState) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.seal")
                .font(.largeTitle)
                .foregroundStyle(AppTheme.emeraldSuccess)
            Text("Bu filtrede açık hata yok")
                .font(.headline.weight(.medium))
                .foregroundStyle(AppTheme.textPrimary)
            Text("Mikro-sprint, check-in ve denemede yanlış yaptığın ya da boş bıraktığın sorular buraya eklenir")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(AppTheme.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct MistakeVaultScreen_Previews: PreviewProvider {
    static var previews: some View {
        MistakeVaultScreen(
            viewModel: MistakeVaultViewModel(container: AppDependencyContainer())
        )
    }
}
