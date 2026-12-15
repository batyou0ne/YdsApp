import SwiftUI

/// 3 Boyutlu Kelime, Zorunlu Edat ve YÖKDİL İkizleri Antrenman Ekranı
/// KURAL: Görünüm (View) içinde 3 boyutlu ustalık (`isFullyLearned`) veya puan hesabı bulunmaz; yalnızca `viewModel.state` gözlemlenir ve `viewModel.onEvent(...)` tetiklenir.
public struct Vocab3DScreen: View {
    @ObservedObject private var viewModel: Vocab3DViewModel

    public init(viewModel: Vocab3DViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let state = viewModel.state
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerSection(state: state)

                masterySummaryBanner(state: state)

                trackFilterBar(state: state)

                interactionModeSelector(state: state)

                if let card = state.currentCard {
                    switch state.interactionMode {
                    case .explore3DCard:
                        Vocab3DCardView(
                            card: card,
                            onSelectDimensionQuiz: { dimension in
                                viewModel.onEvent(.switchInteractionMode(.dimensionQuiz))
                                viewModel.onEvent(.selectDimensionTab(dimension))
                            },
                            onPronounce: { text in
                                viewModel.onEvent(.pronounce(text))
                            }
                        )

                        Button {
                            viewModel.onEvent(.switchInteractionMode(.dimensionQuiz))
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.shield")
                                Text("Üç boyut testine geç · +0.15 puan")
                                    .font(.subheadline.weight(.medium))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(AppTheme.Colors.primary500)
                            .foregroundStyle(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)

                    case .dimensionQuiz:
                        dimensionQuizView(state: state, card: card)

                    case .wordRace:
                        wordRaceView(race: state.wordRace)
                    }

                    if state.interactionMode != .wordRace {
                        cardNavigationFooter(state: state)
                    }
                }
            }
            .padding(20)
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
                reasonMessageTr: state.paywallReasonTr,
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

    // MARK: - Subviews

    @ViewBuilder
    private func wordRaceView(race: WordRaceViewState) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            switch race.phase {
            case .ready:
                VStack(alignment: .leading, spacing: 8) {
                    Text("60 saniyede kaç anlam bilirsin")
                        .font(AppTheme.Typography.titleMedium)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Kelimeyi gör, doğru anlamı seç. Kaçırdıkların sonunda listelenir")
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                    if race.bestCorrectCount > 0 {
                        Text("En iyin \(race.bestCorrectCount) doğru")
                            .font(AppTheme.Typography.meta)
                            .foregroundStyle(AppTheme.textMuted)
                    }
                }
                raceButton("Yarışı başlat") { viewModel.onEvent(.startWordRace) }

            case .running:
                HStack {
                    Text(race.timerText)
                        .font(.system(size: 28, weight: .regular, design: .serif).monospacedDigit())
                        .foregroundStyle(race.remainingSeconds <= 10 ? AppTheme.Colors.error : AppTheme.textPrimary)
                    Spacer()
                    Text("\(race.correctCount) doğru · \(race.wrongCount) yanlış")
                        .font(AppTheme.Typography.meta)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                ProgressView(value: Double(race.remainingSeconds), total: Double(WordRaceUseCase.durationSeconds))
                    .tint(AppTheme.Colors.primary500)
                if let question = race.question {
                    Text(question.headword)
                        .font(.system(size: 32, weight: .regular, design: .serif))
                        .foregroundStyle(AppTheme.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 8)
                    ForEach(Array(question.options.enumerated()), id: \.element) { index, option in
                        QuestionOptionTile(
                            optionLetter: ["A", "B", "C", "D", "E"][index],
                            optionText: option,
                            action: { viewModel.onEvent(.selectWordRaceOption(option)) }
                        )
                    }
                }
                Button("Bitir") { viewModel.onEvent(.stopWordRace) }
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .frame(maxWidth: .infinity)

            case .finished:
                VStack(alignment: .leading, spacing: 8) {
                    Text(race.isNewBest ? "Yeni rekor" : "Süre doldu")
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("\(race.correctCount) doğru")
                        .font(.system(size: 36, weight: .regular, design: .serif).monospacedDigit())
                        .foregroundStyle(AppTheme.textPrimary)
                    if let result = race.result {
                        Text(result.summaryTr)
                            .font(AppTheme.Typography.meta)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    if !race.missedHeadwords.isEmpty {
                        Text("Tekrar et: " + race.missedHeadwords.joined(separator: " · "))
                            .font(AppTheme.Typography.bodyMedium)
                            .foregroundStyle(AppTheme.textPrimary)
                            .padding(.top, 4)
                    }
                }
                raceButton("Tekrar yarış") { viewModel.onEvent(.startWordRace) }
            }
        }
        .padding(20)
        .background(AppTheme.Colors.surface)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.borderSubtle, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func raceButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(AppTheme.Typography.bodyLarge)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(AppTheme.Colors.primary500)
                .foregroundStyle(AppTheme.Colors.textOnPrimary)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }

    private func headerSection(state: Vocab3DViewState) -> some View {
        ScreenHeader(
            title: "Kelime",
            subtitle: "Anlam, edat ve eş anlam birlikte",
            scoreText: state.formattedCurrentScore
        )
    }

    private func masterySummaryBanner(state: Vocab3DViewState) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle")
                .foregroundStyle(AppTheme.textMuted)
            Text(state.masterySummaryBannerTr)
                .font(.caption.weight(.medium))
                .foregroundStyle(AppTheme.textPrimary)
            Spacer()
            Text(state.progressPositionText)
                .font(.caption2.weight(.medium))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .padding(12)
        .background(AppTheme.surfaceCard)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.borderSubtle, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func trackFilterBar(state: Vocab3DViewState) -> some View {
        TrackSegmentedControl(
            selected: state.selectedTrack,
            isPro: state.profile.subscriptionTier.isPro
        ) { track in
            viewModel.onEvent(.selectTrack(track))
        }
    }

    private func interactionModeSelector(state: Vocab3DViewState) -> some View {
        QuietSegmentedControl(
            items: Vocab3DInteractionMode.allCases,
            selected: state.interactionMode,
            title: { $0.titleTr }
        ) { mode in
            viewModel.onEvent(.switchInteractionMode(mode))
        }
    }

    // MARK: - 3D Dimension Quiz View

    private func dimensionQuizView(state: Vocab3DViewState, card: Vocab3DCard) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                HStack(spacing: 8) {
                    Text(card.headword)
                        .font(.title3.weight(.medium))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(state.activeDimensionTab == .preposition ? "___" : card.mandatoryPreposition.lowercased())
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(AppTheme.purplePreposition.opacity(0.22))
                        .foregroundStyle(AppTheme.purplePreposition)
                        .clipShape(Capsule())
                }

                Spacer()

                if card.isFullyLearned {
                    Text("Tam öğrenildi · 3/3")
                        .font(.system(size: 10, weight: .medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(AppTheme.emeraldSuccess.opacity(0.22))
                        .foregroundStyle(AppTheme.emeraldSuccess)
                        .clipShape(Capsule())
                }
            }

            HStack(spacing: 8) {
                quizDimensionTabButton(
                    dimension: .meaning,
                    title: "1. Anlam",
                    isMastered: card.masteryProgress.isMeaningMastered,
                    isActive: state.activeDimensionTab == .meaning
                )
                quizDimensionTabButton(
                    dimension: .preposition,
                    title: "2. Edat",
                    isMastered: card.masteryProgress.isPrepositionMastered,
                    isActive: state.activeDimensionTab == .preposition
                )
                quizDimensionTabButton(
                    dimension: .synonym,
                    title: "3. Eş anlam",
                    isMastered: card.masteryProgress.isSynonymMastered,
                    isActive: state.activeDimensionTab == .synonym
                )
            }

            if let quiz = state.currentQuizState {
                VStack(alignment: .leading, spacing: 16) {
                    Text(quiz.promptTitleTr)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(AppTheme.cyanMainSubject)

                    Text(quiz.promptStem)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(spacing: 10) {
                        ForEach(quiz.options, id: \.self) { option in
                            quizOptionButton(quiz: quiz, option: option)
                        }
                    }
                }
                .padding(16)
                .background(AppTheme.backgroundDark.opacity(0.55))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }

            if let feedback = state.lastEvaluationFeedbackTr {
                HStack(alignment: .top, spacing: 10) {
                    Image(
                        systemName: state.currentQuizState?.isCorrect == true
                            ? "checkmark.seal"
                            : "exclamationmark.triangle"
                    )
                    .foregroundStyle(
                        state.currentQuizState?.isCorrect == true
                            ? AppTheme.emeraldSuccess
                            : AppTheme.coralConjunction
                    )

                    VStack(alignment: .leading, spacing: 4) {
                        if let delta = state.lastEarnedScoreDeltaText {
                            Text("Puan artışı \(delta)")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(AppTheme.emeraldSuccess)
                        }
                        Text(feedback)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer()
                }
                .padding(16)
                .background(
                    (state.currentQuizState?.isCorrect == true ? AppTheme.emeraldSuccess : AppTheme.coralConjunction)
                        .opacity(0.16)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .riseTransition()
            }

            if state.currentQuizState?.isAnswered == true {
                Button {
                    viewModel.onEvent(.advanceToNextQuizOrCard)
                } label: {
                    HStack(spacing: 8) {
                        Text(
                            card.isFullyLearned
                                ? "Tam öğrenildi · sıradaki kelime"
                                : "Sıradaki boyut"
                        )
                        .font(.subheadline.weight(.medium))
                        Image(systemName: "arrow.right")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(AppTheme.Colors.primary500)
                    .foregroundStyle(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(20)
        .background(AppTheme.surfaceCard)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppTheme.borderSubtle, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .animation(AppTheme.standardAnimation, value: state.lastEvaluationFeedbackTr)
    }

    private func quizDimensionTabButton(
        dimension: VocabQuizDimension,
        title: String,
        isMastered: Bool,
        isActive: Bool
    ) -> some View {
        Button {
            viewModel.onEvent(.selectDimensionTab(dimension))
        } label: {
            HStack(spacing: 4) {
                Image(systemName: isMastered ? "checkmark.circle.fill" : "circle")
                    .font(.caption2)
                    .foregroundStyle(isMastered ? AppTheme.emeraldSuccess : AppTheme.textSecondary)
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(isActive ? AppTheme.textPrimary : AppTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(isActive ? AppTheme.surfaceElevated : AppTheme.backgroundDark.opacity(0.45))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isActive ? AppTheme.Colors.primary500 : Color.clear, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }

    private func quizOptionButton(quiz: Vocab3DQuizQuestionState, option: String) -> some View {
        let isSelected = quiz.selectedOption == option
        let isCorrectOption = option == quiz.correctOption

        let borderColor: Color
        let backgroundColor: Color
        if quiz.isAnswered {
            if isCorrectOption {
                borderColor = AppTheme.emeraldSuccess
                backgroundColor = AppTheme.emeraldSuccess.opacity(0.20)
            } else if isSelected {
                borderColor = AppTheme.coralConjunction
                backgroundColor = AppTheme.coralConjunction.opacity(0.20)
            } else {
                borderColor = AppTheme.borderSubtle
                backgroundColor = AppTheme.surfaceCard
            }
        } else {
            borderColor = isSelected ? AppTheme.Colors.primary500 : Color.clear
            backgroundColor = AppTheme.surfaceCard
        }

        return Button {
            viewModel.onEvent(.selectQuizOption(option))
        } label: {
            HStack {
                Text(option)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.textPrimary)
                    .multilineTextAlignment(.leading)

                Spacer()

                if quiz.isAnswered {
                    if isCorrectOption {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(AppTheme.emeraldSuccess)
                    } else if isSelected {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(AppTheme.coralConjunction)
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(backgroundColor)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(borderColor, lineWidth: quiz.isAnswered && (isCorrectOption || isSelected) ? 2 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .disabled(quiz.isAnswered)
    }

    private func cardNavigationFooter(state: Vocab3DViewState) -> some View {
        HStack(spacing: 12) {
            Button {
                viewModel.onEvent(.previousCard)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.left")
                    Text("Önceki kelime")
                }
                .font(.caption.weight(.medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(AppTheme.surfaceCard)
                .foregroundStyle(state.canGoPrevious ? AppTheme.textPrimary : AppTheme.textMuted)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .disabled(!state.canGoPrevious)

            Button {
                viewModel.onEvent(.nextCard)
            } label: {
                HStack(spacing: 6) {
                    Text("Sonraki kelime")
                    Image(systemName: "chevron.right")
                }
                .font(.caption.weight(.medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(AppTheme.surfaceCard)
                .foregroundStyle(state.canGoNext ? AppTheme.textPrimary : AppTheme.textMuted)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .disabled(!state.canGoNext)
        }
    }
}
