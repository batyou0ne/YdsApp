import SwiftUI

/// Mikro-Sprint Antrenman Ekranı:
/// 1. 10 Saniyede Çeviri Avı (.translation10SecHunt)
/// 2. Artı / Eksi Bağlaç Radarı (.conjunctionPolarityRadar)
/// 3. Akış Bozan Dedektifi (.irrelevantSentenceDetective)
/// 4. Cloze & Diyalog Hız Sprinti (.clozeAndDialogueSprint)
/// KURAL: Görünüm (View) içinde sayaç, puan veya freemium hesabı bulunmaz; yalnızca `viewModel.state` okunur ve `viewModel.onEvent(...)` çağrılır.
public struct MicroSprintScreen: View {
    @ObservedObject private var viewModel: MicroSprintViewModel

    public init(viewModel: MicroSprintViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let state = viewModel.state
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerSection(state: state)

                sprintModeSelectorBar(state: state)

                trackFilterBar(state: state)

                if let question = state.currentQuestion {
                    liveTimerAndProgressCard(state: state, question: question)

                    questionStemAndClueCard(state: state, question: question)

                    if state.selectedMode == .conjunctionPolarityRadar {
                        conjunctionPolarityRadarBox(state: state)
                    }

                    optionsListSection(state: state, question: question)

                    if state.isQuestionSubmitted {
                        if state.isCurrentAnswerCorrect, let correctOption = state.currentSelectedOption {
                            correctAnswerCelebrationCard(option: correctOption)
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                        } else if let wrongOption = state.activeDistractorCoachOption {
                            DistractorCoachSheetView(
                                selectedWrongOption: wrongOption,
                                correctOption: question.correctOption,
                                category: question.category,
                                isDetailsBlurred: state.isDistractorDetailsBlurred,
                                onUnlockProCoach: {
                                    viewModel.onEvent(
                                        .openPaywall(
                                            "Düştüğün tuzağın açıklaması ve doğru şıkkı bulduran kural Pro'da."
                                        )
                                    )
                                },
                                onContinueNextQuestion: {
                                    viewModel.onEvent(.dismissDistractorCoachAndAdvance)
                                }
                            )
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                        }
                    }
                }
            }
            .padding(20)
            .animation(AppTheme.standardAnimation, value: state.isQuestionSubmitted)
            .animation(.easeInOut(duration: 0.25), value: state.isStemBlurredExpectClues)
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

    // MARK: - 1. Üst Başlık ve Canlı Puan Özeti

    private func headerSection(state: MicroSprintViewState) -> some View {
        ScreenHeader(
            title: "Mikro-sprint",
            subtitle: state.selectedMode.subtitleTr,
            scoreText: state.formattedCurrentScore,
            scoreNote: state.formattedSessionDeltaText
        )
    }

    // MARK: - 2. Mod Seçici Çubuk (4 Oynanabilir Sprint Modu)

    private func sprintModeSelectorBar(state: MicroSprintViewState) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(MicroSprintMode.playableModes, id: \.self) { mode in
                    let isSelected = state.selectedMode == mode
                    Button {
                        viewModel.onEvent(.selectSprintMode(mode))
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: mode.iconSystemName)
                                .font(.system(size: 15))
                                .foregroundStyle(AppTheme.textMuted)
                                .frame(width: 18)
                            Text(mode.titleTr)
                                .font(AppTheme.Typography.label)
                                .foregroundStyle(isSelected ? AppTheme.textPrimary : AppTheme.textSecondary)
                            Text(mode.badgeTextTr)
                                .font(AppTheme.Typography.meta)
                                .foregroundStyle(AppTheme.textMuted)
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 36)
                        .background(isSelected ? AppTheme.Colors.surface : AppTheme.Colors.muted)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(isSelected ? AppTheme.Colors.primary500 : Color.clear, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 3. Akademik Alan Filtresi

    private func trackFilterBar(state: MicroSprintViewState) -> some View {
        TrackSegmentedControl(
            selected: state.selectedTrack,
            isPro: state.profile.subscriptionTier.isPro
        ) { track in
            viewModel.onEvent(.selectTrack(track))
        }
    }

    // MARK: - 4. Canlı Geri Sayım Çubuğu

    private func liveTimerAndProgressCard(state: MicroSprintViewState, question: SprintQuestion) -> some View {
        // Renk yalnızca süre azalınca devreye girer: normalde nötr, yarıda amber, son saniyelerde kırmızı
        let timerColor: Color = state.isTimerUrgent
            ? AppTheme.Colors.error
            : (state.remainingSeconds <= state.totalLimitSeconds / 2 ? AppTheme.Colors.warning : AppTheme.textPrimary)

        return VStack(spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(question.category.shortTitleTr)
                    .font(AppTheme.Typography.label)
                    .foregroundStyle(AppTheme.textPrimary)
                Text(state.progressPositionText)
                    .font(AppTheme.Typography.meta)
                    .foregroundStyle(AppTheme.textMuted)

                Spacer()

                Text("\(state.remainingSeconds) sn")
                    .font(.system(size: 17, weight: .medium).monospacedDigit())
                    .foregroundStyle(timerColor)
                    .contentTransition(.numericText(countsDown: true))
                    .accessibilityLabel("Kalan süre \(state.remainingSeconds) saniye")
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(AppTheme.Colors.muted)
                    Capsule()
                        .fill(timerColor == AppTheme.textPrimary ? AppTheme.Colors.neutral500 : timerColor)
                        .frame(width: max(4, geo.size.width * state.timerProgressFraction))
                        .animation(.linear(duration: 0.9), value: state.remainingSeconds)
                }
            }
            .frame(height: 4)
        }
        .padding(16)
        .background(AppTheme.surfaceCard)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.card)
                .stroke(AppTheme.borderSubtle, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
    }

    // MARK: - 5. Moda Özel Soru Kökü ve Parlayan İpuçları Kartı

    private func questionStemAndClueCard(state: MicroSprintViewState, question: SprintQuestion) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            if state.selectedMode == .translation10SecHunt {
                HStack {
                    Spacer()
                    Button {
                        viewModel.onEvent(.toggleTranslationBlurClueMode)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: state.isStemBlurredExpectClues ? "eye" : "text.magnifyingglass")
                                .font(.system(size: 13))
                            Text(state.isStemBlurredExpectClues ? "Tüm cümleyi göster" : "Yalnızca ipuçları")
                                .font(AppTheme.Typography.caption)
                        }
                        .foregroundStyle(AppTheme.textSecondary)
                        .padding(.horizontal, 10)
                        .frame(height: 28)
                        .background(AppTheme.Colors.muted)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }

            // Soru kökü: çeviri avında sıradan kısımlar soluk, ana yüklem ve bağlaç renkli
            buildHighlightedStemText(state: state)
                .lineSpacing(6)
                .fixedSize(horizontal: false, vertical: true)

            // İpuçları: renkli nokta, kökte vurgulanan kelimeyle aynı rengi taşır
            if !question.highlightedClues.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    Text(clueSectionHeadline(for: state.selectedMode))
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .padding(.bottom, 4)

                    ForEach(question.highlightedClues) { clue in
                        let clueColor = AppTheme.clueColor(for: clue.clueType)
                        Rectangle().fill(AppTheme.borderSubtle).frame(height: 1)
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Circle()
                                .fill(clueColor)
                                .frame(width: 8, height: 8)
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(alignment: .firstTextBaseline, spacing: 8) {
                                    Text(clue.matchedSubstring)
                                        .font(AppTheme.Typography.bodyMedium.weight(.medium))
                                        .foregroundStyle(clueColor)
                                    Text(clue.clueType.labelTr)
                                        .font(AppTheme.Typography.caption)
                                        .foregroundStyle(AppTheme.textMuted)
                                }
                                Text(clue.explanationTr)
                                    .font(AppTheme.Typography.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 10)
                    }
                }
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

    private func buildHighlightedStemText(state: MicroSprintViewState) -> Text {
        let shouldDimNonClues = (state.selectedMode == .translation10SecHunt && state.isStemBlurredExpectClues)
        var combined = Text("")

        for fragment in state.currentStemFragments {
            if let clueType = fragment.clueType {
                let color = AppTheme.clueColor(for: clueType)
                combined = combined + Text(fragment.text)
                    .font(.system(.body, design: .serif).weight(.medium))
                    .foregroundColor(color)
            } else {
                let plainColor = shouldDimNonClues
                    ? AppTheme.textMuted.opacity(0.35)
                    : AppTheme.textPrimary
                combined = combined + Text(fragment.text)
                    .font(.system(.body, design: .serif).weight(.medium))
                    .foregroundColor(plainColor)
            }
        }

        return combined
    }

    private func clueSectionHeadline(for mode: MicroSprintMode) -> String {
        switch mode {
        case .translation10SecHunt:
            return "Çeviri ipuçları: ana yüklem ve bağlaç"
        case .conjunctionPolarityRadar:
            return "Bağlaç yönü: sol ve sağ cümle"
        case .irrelevantSentenceDetective:
            return "Anlamı bozan cümle: zamir köprüsü ve konu kayması"
        case .readingAndParagraphLab:
            return "Okuma: soru kökünden metne"
        case .clozeAndDialogueSprint, .diagnosticMiniTest:
            return "Sınav ipuçları"
        }
    }

    // MARK: - 6. Artı / Eksi Bağlaç Radarı Kutusu (.conjunctionPolarityRadar)

    private func conjunctionPolarityRadarBox(state: MicroSprintViewState) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "plus.forwardslash.minus")
                        .foregroundStyle(AppTheme.coralConjunction)
                    Text("1. adım · boşluğun iki yanındaki anlam yönü")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.coralConjunction)
                }

                Spacer()

                if state.isPolarityRadarVerified {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.seal")
                        Text("Yön bulundu")
                    }
                    .font(.system(size: 10, weight: .medium))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppTheme.emeraldSuccess.opacity(0.22))
                    .foregroundStyle(AppTheme.emeraldSuccess)
                    .clipShape(Capsule())
                }
            }

            HStack(spacing: 12) {
                // Sol Cümle Kutbu Seçici
                VStack(alignment: .leading, spacing: 6) {
                    Text("Boşluktan önceki cümle")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(AppTheme.textSecondary)

                    HStack(spacing: 6) {
                        ForEach(PolarityType.allCases, id: \.self) { polarity in
                            polaritySelectorButton(
                                polarity: polarity,
                                isSelected: state.selectedLeftPolarity == polarity,
                                action: { viewModel.onEvent(.selectLeftPolarity(polarity)) }
                            )
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(
                    systemName: state.isPolarityRadarVerified && state.selectedLeftPolarity != state.selectedRightPolarity
                        ? "arrow.left.arrow.right"
                        : "arrow.right.arrow.left"
                )
                .font(.headline.weight(.medium))
                .foregroundStyle(state.isPolarityRadarVerified ? AppTheme.emeraldSuccess : AppTheme.textSecondary)

                // Sağ Cümle Kutbu Seçici
                VStack(alignment: .leading, spacing: 6) {
                    Text("Boşluktan sonraki cümle")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(AppTheme.textSecondary)

                    HStack(spacing: 6) {
                        ForEach(PolarityType.allCases, id: \.self) { polarity in
                            polaritySelectorButton(
                                polarity: polarity,
                                isSelected: state.selectedRightPolarity == polarity,
                                action: { viewModel.onEvent(.selectRightPolarity(polarity)) }
                            )
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Text(state.polarityRadarStatusTextTr)
                .font(.caption.weight(.medium))
                .foregroundStyle(state.isPolarityRadarVerified ? AppTheme.emeraldSuccess : AppTheme.amberMainVerb)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    (state.isPolarityRadarVerified ? AppTheme.emeraldSuccess : AppTheme.amberMainVerb)
                        .opacity(0.14)
                )
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .padding(16)
        .background(AppTheme.surfaceCard)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(
                    state.isPolarityRadarVerified ? AppTheme.emeraldSuccess : AppTheme.coralConjunction.opacity(0.45),
                    lineWidth: state.isPolarityRadarVerified ? 2 : 1
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func polaritySelectorButton(
        polarity: PolarityType,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let color: Color
        switch polarity {
        case .positive:
            color = AppTheme.emeraldSuccess
        case .negative:
            color = AppTheme.coralConjunction
        case .neutral:
            color = AppTheme.cyanMainSubject
        }

        return Button(action: action) {
            Text("[\(polarity.symbol)]")
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(isSelected ? color.opacity(0.28) : AppTheme.surfaceElevated)
                .foregroundStyle(isSelected ? color : AppTheme.textSecondary)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(isSelected ? color : AppTheme.borderSubtle, lineWidth: isSelected ? 1.5 : 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }

    // MARK: - 7. 5 Şıklı Seçenek Listesi (A..E)

    private func optionsListSection(state: MicroSprintViewState, question: SprintQuestion) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(question.options) { option in
                optionRowButton(state: state, question: question, option: option)
            }
        }
    }

    private func optionRowButton(
        state: MicroSprintViewState,
        question: SprintQuestion,
        option: QuestionOption
    ) -> some View {
        let isSelected = state.selectedOptionId == option.id
        let isCorrect = option.id == question.correctOptionId
        let tileState: OptionTileState
        if state.isQuestionSubmitted {
            tileState = isCorrect ? .correct : (isSelected ? .wrong : .normal)
        } else {
            tileState = isSelected ? .selected : .normal
        }

        return QuestionOptionTile(
            optionLetter: option.id,
            optionText: option.text,
            tileState: tileState
        ) {
            viewModel.onEvent(.selectOption(option.id))
        }
        .disabled(state.isQuestionSubmitted)
    }

    // MARK: - 8. Doğru Cevap Tebrik ve Kural Özeti Kartı

    private func correctAnswerCelebrationCard(option: QuestionOption) -> some View {
        let feedback = option.distractorCoachFeedback

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle")
                        .foregroundStyle(AppTheme.Colors.success)
                    Text("Doğru · +0.15 puan")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.emeraldSuccess)
                }

                Spacer()
            }

            Text(feedback.praiseTextTr)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "scope")
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.amberMainVerb)
                Text(feedback.winningRuleTr)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.amberMainVerb)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.amberMainVerb.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            Button {
                viewModel.onEvent(.nextQuestion)
            } label: {
                HStack(spacing: 8) {
                    Text("Sıradaki soru")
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
        .padding(20)
        .background(AppTheme.surfaceCard)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppTheme.emeraldSuccess.opacity(0.65), lineWidth: 1.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct MicroSprintScreen_Previews: PreviewProvider {
    static var previews: some View {
        MicroSprintScreen(
            viewModel: MicroSprintViewModel(container: AppDependencyContainer())
        )
    }
}
