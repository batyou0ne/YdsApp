import SwiftUI

/// YÖKDİL Deneme Sınavı ekranı: Kurulum → Sınav (gerçek bölüm sırası + süre) → Bölüm Karnesi.
/// View yalnızca `state` okur ve `viewModel.onEvent` gönderir; hiçbir puan/kilit hesabı burada yapılmaz.
public struct YokdilMockExamScreen: View {
    @StateObject private var viewModel: YokdilMockExamViewModel
    @Environment(\.dismiss) private var dismiss

    public init(viewModel: @autoclosure @escaping () -> YokdilMockExamViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    public var body: some View {
        let state = viewModel.state
        NavigationStack {
            Group {
                switch state.phase {
                case .setup: setupView(state)
                case .inProgress: examView(state)
                case .result: resultView(state)
                }
            }
            .background(AppTheme.Colors.appBackground.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        viewModel.onEvent(.dismiss)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.Colors.neutral900)
                    }
                    .accessibilityLabel("Kapat")
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear { viewModel.onEvent(.onAppear) }
        .onChange(of: state.isDismissed) { _, isDismissed in
            if isDismissed { dismiss() }
        }
        .sheet(isPresented: Binding(
            get: { state.isQuestionNavigatorPresented },
            set: { if !$0 { viewModel.onEvent(.closeNavigator) } }
        )) {
            navigatorSheet(state)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: Binding(
            get: { state.reviewItem != nil },
            set: { if !$0 { viewModel.onEvent(.closeReview) } }
        )) {
            if let item = state.reviewItem {
                reviewSheet(item: item, state: state)
            }
        }
        .sheet(isPresented: Binding(
            get: { state.isPaywallSheetPresented },
            set: { if !$0 { viewModel.onEvent(.dismissPaywall) } }
        )) {
            StrategicPaywallSheetView(
                reasonMessageTr: state.paywallReasonTr,
                currentScoreText: String(format: "%.2f", state.result?.projectedScore ?? 0),
                targetScoreText: String(format: "%.2f", state.targetScore),
                selectedTier: .proAnnual,
                onSelectTier: { _ in },
                onActivatePro: { tier in viewModel.onEvent(.upgradeSubscription(tier)) },
                onContinueFree: { viewModel.onEvent(.dismissPaywall) }
            )
        }
    }

    // MARK: - 1. Kurulum

    private func setupView(_ state: YokdilMockExamViewState) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.lg) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("YÖKDİL deneme sınavı")
                        .font(AppTheme.Typography.display)
                        .foregroundStyle(AppTheme.Colors.neutral900)
                    Text("\(state.track.titleTr) kitapçığı · gerçek bölüm sırası · yanlış doğruyu götürmez")
                        .font(AppTheme.Typography.bodyMedium)
                        .foregroundStyle(AppTheme.Colors.neutral500)
                    if let last = state.lastAttemptScore {
                        Text(String(format: "Son denemen %.2f puan", last))
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                            .padding(.top, 2)
                    }
                }

                targetCard(state)

                VStack(spacing: AppTheme.Spacing.md) {
                    ForEach(YokdilMockExamFormat.allCases, id: \.self) { format in
                        formatRow(format, state: state)
                    }
                }

                blueprintCard()

                Button {
                    viewModel.onEvent(.start)
                } label: {
                    HStack {
                        if state.isLoading {
                            ProgressView().tint(.white)
                        }
                        Text(state.isSelectedFormatLocked ? "Pro ile Başlat" : "Denemeyi Başlat")
                            .font(AppTheme.Typography.bodyLarge.weight(.medium))
                        Image(systemName: state.isSelectedFormatLocked ? "lock" : "play.fill")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(AppTheme.Colors.neutral900)
                    .foregroundStyle(AppTheme.Colors.textOnDark)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(state.isLoading)
            }
            .padding(AppTheme.Spacing.screenPadding)
        }
    }

    private func targetCard(_ state: YokdilMockExamViewState) -> some View {
        HStack(spacing: AppTheme.Spacing.base) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Hedef")
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                Text(String(format: "%.2f", state.targetScore))
                    .font(.system(size: 24, weight: .regular, design: .serif).monospacedDigit())
                    .foregroundStyle(AppTheme.Colors.neutral900)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text("Gereken doğru")
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                Text("\(state.requiredCorrectForTarget)/80")
                    .font(.system(size: 24, weight: .regular, design: .serif).monospacedDigit())
                    .foregroundStyle(AppTheme.Colors.neutral900)
            }
        }
        .padding(20)
        .background(AppTheme.Colors.surface)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.Radius.card).stroke(AppTheme.borderSubtle, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
    }

    private func formatRow(_ format: YokdilMockExamFormat, state: YokdilMockExamViewState) -> some View {
        let isSelected = state.selectedFormat == format
        let isLocked = state.lockedFormats.contains(format)
        return Button {
            viewModel.onEvent(.selectFormat(format))
        } label: {
            HStack(spacing: AppTheme.Spacing.md) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? AppTheme.Colors.primary500 : AppTheme.Colors.neutral300)
                VStack(alignment: .leading, spacing: 2) {
                    Text(format.titleTr)
                        .font(AppTheme.Typography.bodyLarge.weight(.medium))
                        .foregroundStyle(AppTheme.Colors.neutral900)
                    Text(format.subtitleTr)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.neutral500)
                }
                Spacer()
                if isLocked {
                    Label("Pro", systemImage: "lock")
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.textMuted)
                } else {
                    Text("Ücretsiz")
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.textMuted)
                        .opacity(state.lockedFormats.isEmpty ? 0 : 1)
                }
            }
            .padding(AppTheme.Spacing.base)
            .background(AppTheme.Colors.surface)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Radius.chip)
                    .stroke(isSelected ? AppTheme.Colors.primary500 : AppTheme.borderSubtle, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.chip))
        }
        .buttonStyle(.plain)
    }

    private func blueprintCard() -> some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text("Gerçek YÖKDİL düzeni · 80 soru · 180 dk")
                .font(AppTheme.Typography.label.weight(.medium))
                .foregroundStyle(AppTheme.Colors.neutral900)
            ForEach(YokdilExamBlueprint.sections) { section in
                HStack {
                    Text(section.questionRangeTr)
                        .font(AppTheme.Typography.meta)
                        .foregroundStyle(AppTheme.textMuted)
                        .frame(width: 54, alignment: .leading)
                    Text(section.titleTr)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.neutral700)
                    Spacer()
                    Text("\(section.recommendedMinutes) dk")
                        .font(AppTheme.Typography.meta)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            Text("+\(YokdilExamBlueprint.reviewBufferMinutes) dk son kontrol: boş kalan her soruyu işaretle")
                .font(AppTheme.Typography.caption)
                .foregroundStyle(AppTheme.Colors.neutral500)
        }
        .padding(AppTheme.Spacing.base)
        .background(AppTheme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
    }

    // MARK: - 2. Sınav

    private func examView(_ state: YokdilMockExamViewState) -> some View {
        VStack(spacing: 0) {
            examHeader(state)
            ScrollView {
                if let item = state.currentItem, let section = state.currentSection {
                    VStack(alignment: .leading, spacing: AppTheme.Spacing.base) {
                        if state.isFirstQuestionOfSection {
                            sectionStrategyCard(section)
                        }
                        Text("Soru \(item.number)")
                            .font(AppTheme.Typography.label.weight(.medium))
                            .foregroundStyle(AppTheme.Colors.neutral500)
                        Text(item.question.stemText)
                            .font(.system(.body, design: .serif))
                            .foregroundStyle(AppTheme.Colors.neutral900)
                            .fixedSize(horizontal: false, vertical: true)
                            .textSelection(.enabled)

                        VStack(spacing: AppTheme.Spacing.sm) {
                            ForEach(item.question.options) { option in
                                QuestionOptionTile(
                                    optionLetter: option.id,
                                    optionText: option.text,
                                    tileState: state.selectedOptionForCurrent == option.id ? .selected : .normal
                                ) {
                                    viewModel.onEvent(.selectOption(optionId: option.id))
                                }
                            }
                        }
                    }
                    .padding(AppTheme.Spacing.screenPadding)
                    .id(item.id)
                }
            }
            examFooter(state)
        }
    }

    private func examHeader(_ state: YokdilMockExamViewState) -> some View {
        VStack(spacing: AppTheme.Spacing.sm) {
            HStack {
                Label(state.formattedTimer, systemImage: "timer")
                    .font(AppTheme.Typography.numeric.monospacedDigit())
                    .foregroundStyle(state.isTimeCritical ? AppTheme.Colors.error : AppTheme.Colors.neutral900)
                Spacer()
                Button {
                    viewModel.onEvent(.toggleNavigator)
                } label: {
                    Label("\(state.answeredCount)/\(state.items.count)", systemImage: "square.grid.3x3.fill")
                        .font(AppTheme.Typography.label.weight(.medium))
                        .foregroundStyle(AppTheme.Colors.primary700)
                }
                .buttonStyle(.plain)
            }
            ProgressView(value: Double(state.currentIndex + 1), total: Double(max(1, state.items.count)))
                .tint(AppTheme.Colors.primary500)
            if let section = state.currentSection {
                Text("\(section.titleTr) · \(section.questionRangeTr)")
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.Colors.neutral500)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, AppTheme.Spacing.screenPadding)
        .padding(.vertical, AppTheme.Spacing.md)
        .background(AppTheme.Colors.surface)
    }

    private func sectionStrategyCard(_ section: YokdilExamSection) -> some View {
        HStack(alignment: .top, spacing: AppTheme.Spacing.md) {
            Image(systemName: "lightbulb")
                .font(.system(size: 15))
                .foregroundStyle(AppTheme.textMuted)
            VStack(alignment: .leading, spacing: 4) {
                Text("\(section.titleTr) · gerçek sınavda ~\(section.recommendedMinutes) dk")
                    .font(AppTheme.Typography.label.weight(.medium))
                    .foregroundStyle(AppTheme.Colors.neutral900)
                Text(section.strategyTipTr)
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.Colors.neutral700)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.Colors.muted)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.chip))
    }

    private func examFooter(_ state: YokdilMockExamViewState) -> some View {
        HStack(spacing: AppTheme.Spacing.md) {
            Button { viewModel.onEvent(.previous) } label: {
                Image(systemName: "chevron.left")
                    .frame(width: 44, height: 44)
                    .background(AppTheme.Colors.muted)
                    .clipShape(Circle())
            }
            .disabled(!state.canGoPrevious)
            .accessibilityLabel("Önceki soru")

            Button { viewModel.onEvent(.toggleFlag) } label: {
                Image(systemName: state.isCurrentFlagged ? "flag.fill" : "flag")
                    .foregroundStyle(state.isCurrentFlagged ? AppTheme.Colors.warning : AppTheme.Colors.neutral700)
                    .frame(width: 44, height: 44)
                    .background(AppTheme.Colors.muted)
                    .clipShape(Circle())
            }
            .accessibilityLabel(state.isCurrentFlagged ? "İşareti kaldır" : "Soruyu işaretle")

            Spacer()

            if state.canGoNext {
                Button { viewModel.onEvent(.next) } label: {
                    HStack {
                        Text("Sonraki")
                        Image(systemName: "chevron.right")
                    }
                    .font(AppTheme.Typography.bodyLarge.weight(.medium))
                    .padding(.horizontal, 24)
                    .frame(height: 44)
                    .background(AppTheme.Colors.neutral900)
                    .foregroundStyle(AppTheme.Colors.textOnDark)
                    .clipShape(Capsule())
                }
            } else {
                Button { viewModel.onEvent(.submit) } label: {
                    Text("Denemeyi bitir")
                        .font(AppTheme.Typography.bodyLarge.weight(.medium))
                        .padding(.horizontal, 24)
                        .frame(height: 44)
                        .background(AppTheme.Colors.primary500)
                        .foregroundStyle(AppTheme.Colors.textOnPrimary)
                        .clipShape(Capsule())
                }
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, AppTheme.Spacing.screenPadding)
        .padding(.vertical, AppTheme.Spacing.md)
        .background(AppTheme.Colors.surface)
    }

    private func navigatorSheet(_ state: YokdilMockExamViewState) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.base) {
                Text("Soru haritası")
                    .font(AppTheme.Typography.titleMedium)
                if state.blankCount > 0 {
                    Text("\(state.blankCount) boş soru var. YÖKDİL'de yanlış doğruyu götürmez; bitirmeden önce hepsini işaretle.")
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.error)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                    ForEach(Array(state.items.enumerated()), id: \.element.id) { index, item in
                        let isAnswered = state.answers[item.question.id] != nil
                        let isFlagged = state.flaggedQuestionIds.contains(item.question.id)
                        Button {
                            viewModel.onEvent(.jumpTo(index: index))
                        } label: {
                            // Optik form balonu: işaretlenen soru mürekkeple dolu, boş soru ince halka
                            ZStack {
                                Circle()
                                    .fill(isAnswered ? AppTheme.Colors.neutral900 : Color.clear)
                                Circle()
                                    .stroke(
                                        isFlagged ? AppTheme.Colors.warning
                                            : (index == state.currentIndex ? AppTheme.Colors.primary500
                                               : (isAnswered ? AppTheme.Colors.neutral900 : AppTheme.Colors.neutral500.opacity(0.6))),
                                        lineWidth: isFlagged || index == state.currentIndex ? 2 : 1
                                    )
                                Text("\(item.number)")
                                    .font(.system(size: 13, weight: .medium).monospacedDigit())
                                    .foregroundStyle(isAnswered ? Color.white : AppTheme.textSecondary)
                            }
                            .frame(width: 40, height: 40)
                            .frame(maxWidth: .infinity)
                            .accessibilityLabel("Soru \(item.number)\(isAnswered ? ", işaretli" : ", boş")\(isFlagged ? ", işaretlendi" : "")")
                        }
                        .buttonStyle(.plain)
                    }
                }
                Button { viewModel.onEvent(.submit) } label: {
                    Text("Denemeyi bitir")
                        .font(AppTheme.Typography.bodyLarge.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(AppTheme.Colors.neutral900)
                        .foregroundStyle(AppTheme.Colors.textOnDark)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(AppTheme.Spacing.screenPadding)
        }
    }

    // MARK: - 3. Sonuç

    private func trendCard(_ trend: YokdilMockExamTrend) -> some View {
        let isUp = (trend.deltaFromPrevious ?? 0) >= 0
        return VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            HStack {
                Text("Deneme trendin")
                    .font(AppTheme.Typography.label.weight(.medium))
                Spacer()
                if let delta = trend.deltaTextTr {
                    Label(delta, systemImage: isUp ? "arrow.up.right" : "arrow.down.right")
                        .font(AppTheme.Typography.label.weight(.medium))
                        .foregroundStyle(isUp ? AppTheme.Colors.success : AppTheme.Colors.error)
                }
            }
            ScoreSparkline(scores: trend.recentScores)
                .frame(height: 44)
            Text(String(format: "%d deneme · en iyi %.2f · son %d ortalaması %.2f", trend.attemptCount, trend.bestScore, min(trend.attemptCount, YokdilMockExamTrendUseCase.rollingWindow), trend.rollingAverage))
                .font(AppTheme.Typography.caption)
                .foregroundStyle(AppTheme.Colors.neutral500)
        }
        .padding(AppTheme.Spacing.base)
        .background(AppTheme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.chip))
    }

    private func resultView(_ state: YokdilMockExamViewState) -> some View {
        ScrollView {
            if let result = state.result {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.lg) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Tahmini YÖKDİL puanı")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(AppTheme.Colors.primary700)
                        Text(String(format: "%.2f", result.projectedScore))
                            .font(.system(size: 56, weight: .regular, design: .serif).monospacedDigit())
                            .foregroundStyle(AppTheme.Colors.neutral900)
                        Text(String(format: "Hedef %.2f · gerçek sınavda ~%d/80 doğru", result.targetScore, result.projectedCorrectOutOf80))
                            .font(AppTheme.Typography.bodyMedium)
                            .foregroundStyle(AppTheme.Colors.neutral500)
                        HStack(spacing: AppTheme.Spacing.md) {
                            statPill("Doğru", result.correctCount, AppTheme.Colors.success)
                            statPill("Yanlış", result.wrongCount, AppTheme.Colors.error)
                            statPill("Boş", result.blankCount, AppTheme.Colors.neutral500)
                        }
                        .padding(.top, 6)
                    }

                    if let trend = state.trend, trend.attemptCount >= 2 {
                        trendCard(trend)
                    }

                    Text(result.recommendationTr)
                        .font(AppTheme.Typography.bodyMedium)
                        .foregroundStyle(AppTheme.Colors.neutral700)
                        .padding(AppTheme.Spacing.base)
                        .background(result.isTargetReached ? AppTheme.Colors.muted : AppTheme.Colors.warning.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.chip))

                    VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
                        Text("Bölüm karnesi · 80 soruluk ölçekte")
                            .font(AppTheme.Typography.titleMedium)
                        ForEach(result.sectionResults) { section in
                            sectionRow(section, isWeakest: section.sectionId == result.weakestSectionId)
                        }
                    }

                    VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                        Text("Soruları incele")
                            .font(AppTheme.Typography.titleMedium)
                        Text("Yanlış ve boş soruların Hata Kumbarası'na eklendi.")
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.Colors.neutral500)
                        ForEach(state.items) { item in
                            reviewRow(item: item, state: state)
                        }
                    }

                    Button { viewModel.onEvent(.restart) } label: {
                        Text("Yeni deneme")
                            .font(AppTheme.Typography.bodyLarge.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(AppTheme.Colors.neutral900)
                            .foregroundStyle(AppTheme.Colors.textOnDark)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(AppTheme.Spacing.screenPadding)
            }
        }
    }

    private func statPill(_ title: String, _ value: Int, _ color: Color) -> some View {
        HStack(spacing: 4) {
            Text("\(value)").font(AppTheme.Typography.label.weight(.medium))
            Text(title).font(AppTheme.Typography.caption)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(color.opacity(0.14))
        .foregroundStyle(color)
        .clipShape(Capsule())
    }

    private func sectionRow(_ section: YokdilSectionResult, isWeakest: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(section.titleTr)
                    .font(AppTheme.Typography.label.weight(.medium))
                    .foregroundStyle(AppTheme.Colors.neutral900)
                if isWeakest {
                    Text("Öncelik")
                        .font(.system(size: 9, weight: .medium))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(AppTheme.Colors.error.opacity(0.16))
                        .foregroundStyle(AppTheme.Colors.error)
                        .clipShape(Capsule())
                }
                Spacer()
                Text(String(format: "%.2f / %.2f", section.projectedPoints, section.examMaxPoints))
                    .font(AppTheme.Typography.label.monospacedDigit())
                    .foregroundStyle(AppTheme.Colors.neutral700)
            }
            ProgressView(value: section.projectedPoints, total: max(0.01, section.examMaxPoints))
                .tint(isWeakest ? AppTheme.Colors.error : AppTheme.Colors.primary500)
            Text("\(section.correctCount)/\(section.totalQuestions) doğru · \(section.blankCount) boş")
                .font(AppTheme.Typography.caption)
                .foregroundStyle(AppTheme.Colors.neutral500)
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.chip))
    }

    private func reviewRow(item: YokdilMockExamItem, state: YokdilMockExamViewState) -> some View {
        let answer = state.answers[item.question.id]
        let isCorrect = answer == item.question.correctOptionId
        let icon = answer == nil ? "circle.dashed" : (isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
        let color = answer == nil ? AppTheme.Colors.neutral500 : (isCorrect ? AppTheme.Colors.success : AppTheme.Colors.error)
        return Button {
            viewModel.onEvent(.openReview(questionId: item.question.id))
        } label: {
            HStack(spacing: AppTheme.Spacing.md) {
                Image(systemName: icon).foregroundStyle(color)
                Text("\(item.number). \(item.question.category.shortTitleTr)")
                    .font(AppTheme.Typography.bodyMedium)
                    .foregroundStyle(AppTheme.Colors.neutral900)
                Spacer()
                Text(answer ?? "–")
                    .font(AppTheme.Typography.label.weight(.medium))
                    .foregroundStyle(color)
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(AppTheme.Colors.neutral300)
            }
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func reviewSheet(item: YokdilMockExamItem, state: YokdilMockExamViewState) -> some View {
        let question = item.question
        let answer = state.answers[question.id]
        let correctOption = question.correctOption
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.base) {
                Text("Soru \(item.number) · \(question.category.shortTitleTr)")
                    .font(AppTheme.Typography.label.weight(.medium))
                    .foregroundStyle(AppTheme.Colors.neutral500)
                Text(question.stemText)
                    .font(.system(.body, design: .serif))
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(question.options) { option in
                    QuestionOptionTile(
                        optionLetter: option.id,
                        optionText: option.text,
                        tileState: option.id == question.correctOptionId ? .correct : (option.id == answer ? .wrong : .normal)
                    ) {}
                    .allowsHitTesting(false)
                }
                if let answer, answer != question.correctOptionId,
                   let wrong = question.options.first(where: { $0.id == answer }) {
                    DistractorCoachSheetView(
                        selectedWrongOption: wrong,
                        correctOption: correctOption,
                        category: question.category,
                        isDetailsBlurred: state.isPaywallBlurActive,
                        onUnlockProCoach: {
                            viewModel.onEvent(.closeReview)
                            viewModel.onEvent(.openPaywall(reasonTr: "Denemedeki her çeldiricinin tuzak açıklaması ve kazandıran kural Pro'da."))
                        },
                        onContinueNextQuestion: { viewModel.onEvent(.closeReview) }
                    )
                } else if let correctOption {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(answer == nil ? "Boş bıraktın — kazandıran kural:" : "Doğru. Kazandıran kural:")
                            .font(AppTheme.Typography.label.weight(.medium))
                        Text(correctOption.distractorCoachFeedback.winningRuleTr)
                            .font(AppTheme.Typography.bodyMedium)
                            .blur(radius: state.isPaywallBlurActive && answer == nil ? 6 : 0)
                    }
                    .padding(AppTheme.Spacing.base)
                    .background(AppTheme.Colors.muted)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.chip))
                }
            }
            .padding(AppTheme.Spacing.screenPadding)
        }
    }
}
