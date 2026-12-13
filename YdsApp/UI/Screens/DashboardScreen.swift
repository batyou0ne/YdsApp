import SwiftUI

/// Ana Ekran (Dashboard): Canlı Puan İbresi, Günün 15 Dakikalık Reçetesi (14 Adım) ve Soru Tipi Karnesi
public struct DashboardScreen: View {
    @ObservedObject private var viewModel: DashboardViewModel
    private let container: AppDependencyContainer

    public init(viewModel: DashboardViewModel, container: AppDependencyContainer = AppDependencyContainer()) {
        self.viewModel = viewModel
        self.container = container
    }

    public var body: some View {
        let state = viewModel.state
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                topStatusHeader(state: state)
                    .padding(.bottom, 4)

                if let banner = state.workoutCompletionBannerTr {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: "checkmark.circle")
                            .font(.system(size: 15))
                            .foregroundStyle(AppTheme.Colors.success)
                        Text(banner)
                            .font(AppTheme.Typography.bodyMedium)
                            .foregroundStyle(AppTheme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                    .background(AppTheme.Colors.success.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.chip))
                }

                // 1. Tahmini puan göstergesi (ekranın tek zengin öğesi)
                ScoreGaugeView(
                    headerText: "\(state.profile.targetExam.displayName) · \(state.profile.academicTrack.shortTitleTr)",
                    streakDays: state.profile.streakDays,
                    currentScoreText: state.formattedCurrentScore,
                    todayDeltaText: state.formattedTodayDelta,
                    isTodayPositive: state.profile.todayEarnedScoreDelta > 0,
                    sinceBaselineText: state.sinceBaselineDeltaTr,
                    targetScoreText: state.formattedTargetScore,
                    neededScoreText: state.formattedNeededScore,
                    gaugeFraction: state.gaugeProgressFraction,
                    targetFraction: state.gaugeTargetFraction
                )

                // 2. e-YÖKDİL geri sayım + deneme
                yokdilMockExamCard(state: state)

                // 3. Haftalık check-in
                weeklyCheckInCard(state: state)

                // 4. Alan seçimi
                academicTrackFilterBar(state: state)
                    .padding(.top, 8)

                // 5. Günün planı
                dailyPrescriptionCard(state: state)

                // 6. Soru tipi karnesi
                ScoreReportCardView(reportCard: state.reportCard)
            }
            .padding(.horizontal, AppTheme.Spacing.screenPadding)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .background(AppTheme.Colors.appBackground.ignoresSafeArea())
        .onAppear {
            viewModel.onEvent(.onAppear)
        }
        .fullScreenCover(
            isPresented: Binding(
                get: { state.isWeeklyCheckInSheetPresented },
                set: { if !$0 { viewModel.onEvent(.dismissWeeklyCheckIn) } }
            )
        ) {
            WeeklyCheckInScreen(viewModel: WeeklyCheckInViewModel(container: container))
        }
        .fullScreenCover(
            isPresented: Binding(
                get: { state.isMockExamPresented },
                set: { if !$0 { viewModel.onEvent(.dismissMockExam) } }
            )
        ) {
            YokdilMockExamScreen(viewModel: YokdilMockExamViewModel(container: container))
        }
        .sheet(
            isPresented: Binding(
                get: { state.isPaywallPresented },
                set: { if !$0 { viewModel.onEvent(.dismissPaywall) } }
            )
        ) {
            StrategicPaywallSheetView(
                reasonMessageTr: state.paywallTriggerReasonTr,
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

    private func topStatusHeader(state: DashboardViewState) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Pano")
                    .font(AppTheme.Typography.display)
                    .foregroundStyle(AppTheme.textPrimary)
                Text(state.freeTierGatingSubtitleTr)
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer(minLength: 8)

            if !state.profile.subscriptionTier.isPro {
                Button {
                    viewModel.onEvent(.openPaywall(reasonTr: "Günlük planın 14 adımının tamamı, sınırsız Cümle Röntgeni ve Çeldirici Koçu Pro'da."))
                } label: {
                    Text("Pro'ya geç")
                        .font(AppTheme.Typography.label)
                        .foregroundStyle(AppTheme.textPrimary)
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        .background(AppTheme.Colors.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(AppTheme.borderSubtle, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .bouncyPressEffect()
            }

            Button {
                viewModel.onEvent(.restartOnboardingDiagnostic)
            } label: {
                Image(systemName: "stethoscope")
                    .font(.system(size: 16))
                    .foregroundStyle(AppTheme.textSecondary)
                    .frame(width: 32, height: 32)
                    .background(AppTheme.Colors.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(AppTheme.borderSubtle, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .bouncyPressEffect()
            .accessibilityLabel("Seviye tespitini yeniden yap")
        }
    }

    private func academicTrackFilterBar(state: DashboardViewState) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Alan kitapçığı")
                .font(AppTheme.Typography.caption)
                .foregroundStyle(AppTheme.textSecondary)
            HStack(spacing: 4) {
                ForEach(AcademicTrack.yokdilTracks, id: \.self) { track in
                    let isSelected = state.profile.academicTrack == track
                    let isLocked = !isSelected && !state.profile.subscriptionTier.isPro
                    Button {
                        viewModel.onEvent(.selectAcademicTrackFilter(track))
                    } label: {
                        HStack(spacing: 4) {
                            Text(track.shortTitleTr)
                                .font(AppTheme.Typography.label)
                            if isLocked {
                                Image(systemName: "lock")
                                    .font(.system(size: 11))
                            }
                        }
                        .foregroundStyle(isSelected ? AppTheme.textPrimary : AppTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 32)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(isSelected ? AppTheme.Colors.surface : Color.clear)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(isSelected ? AppTheme.borderSubtle : Color.clear, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(4)
            .background(AppTheme.Colors.muted)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func dailyPrescriptionCard(state: DashboardViewState) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Günün 15 dakikalık planı")
                        .font(AppTheme.Typography.titleMedium)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("5 kelime · 2 cümle röntgeni · 5 mikro-sprint · 2 hata tekrarı")
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer(minLength: 8)
                Text("\(state.dailyPrescription.completedStepsCount)/\(state.dailyPrescription.totalStepsCount)")
                    .font(AppTheme.Typography.meta)
                    .foregroundStyle(AppTheme.textMuted)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(AppTheme.Colors.muted)
                    Capsule()
                        .fill(AppTheme.Colors.primary500)
                        .frame(width: geo.size.width * state.dailyPrescription.progressFraction)
                }
            }
            .frame(height: 4)

            Button {
                viewModel.onEvent(.startNextPrescriptionStep)
            } label: {
                Text(state.prescriptionButtonTitleTr)
                    .font(AppTheme.Typography.bodyLarge)
                    .foregroundStyle(AppTheme.Colors.textOnPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(AppTheme.Colors.primary500)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .bouncyPressEffect()

            VStack(spacing: 0) {
                ForEach(Array(state.dailyPrescription.steps.enumerated()), id: \.element.id) { index, step in
                    if index > 0 {
                        Rectangle().fill(AppTheme.borderSubtle).frame(height: 1).padding(.leading, 40)
                    }
                    Button {
                        viewModel.onEvent(.tapPrescriptionStep(step))
                    } label: {
                        prescriptionRow(step)
                    }
                    .buttonStyle(.plain)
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

    private func prescriptionRow(_ step: DailyPrescriptionStep) -> some View {
        HStack(spacing: 12) {
            AnswerBubble(number: step.stepIndex, isMarked: step.isCompleted, isLocked: step.isLockedForFreeTier)

            VStack(alignment: .leading, spacing: 2) {
                Text(step.titleTr)
                    .font(AppTheme.Typography.bodyMedium.weight(.medium))
                    .foregroundStyle(step.isLockedForFreeTier ? AppTheme.textMuted : AppTheme.textPrimary)
                    .lineLimit(1)
                Text(step.subtitleTr)
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            if step.isLockedForFreeTier {
                Text("Pro")
                    .font(AppTheme.Typography.meta)
                    .foregroundStyle(AppTheme.textMuted)
            } else {
                Text(String(format: "+%.2f", step.estimatedScoreImpact))
                    .font(AppTheme.Typography.meta)
                    .foregroundStyle(step.isCompleted ? AppTheme.Colors.success : AppTheme.textMuted)
            }
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }

    private func yokdilMockExamCard(state: DashboardViewState) -> some View {
        Button {
            viewModel.onEvent(.openMockExam)
        } label: {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(state.examSessionTitleTr)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(state.daysRemainingUntilExam) gün")
                            .font(.system(size: 28, weight: .regular, design: .serif).monospacedDigit())
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("kaldı")
                            .font(AppTheme.Typography.bodyMedium)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    if let gain = state.requiredDailyGainTr {
                        Text("Hedef için günde \(gain)")
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                Rectangle().fill(AppTheme.borderSubtle).frame(height: 1)

                HStack(spacing: 10) {
                    Image(systemName: "doc.text")
                        .font(.system(size: 16))
                        .foregroundStyle(AppTheme.textMuted)
                        .frame(width: 20)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Deneme sınavı")
                            .font(AppTheme.Typography.bodyMedium.weight(.medium))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(state.mockExamSubtitleTr)
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(AppTheme.textMuted)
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
        .bouncyPressEffect()
    }

    private func weeklyCheckInCard(state: DashboardViewState) -> some View {
        Button {
            viewModel.onEvent(.openWeeklyCheckIn)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "calendar")
                    .font(.system(size: 16))
                    .foregroundStyle(AppTheme.textMuted)
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(state.checkInCardTitleTr)
                            .font(AppTheme.Typography.bodyMedium.weight(.medium))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(state.checkInStatusTr)
                            .font(AppTheme.Typography.caption.weight(.medium))
                            .foregroundStyle(state.checkInEligibility.isEligible ? AppTheme.Colors.primary700 : AppTheme.textMuted)
                    }
                    Text(state.checkInCardSubtitleTr)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text(state.lastCheckInScoreDisplayTr)
                        .font(AppTheme.Typography.meta)
                        .foregroundStyle(AppTheme.textMuted)
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppTheme.textMuted)
            }
            .padding(20)
            .background(AppTheme.surfaceCard)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Radius.card)
                    .stroke(AppTheme.borderSubtle, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
        }
        .bouncyPressEffect()
    }
}

/// İmza detayı: optik formdaki cevap balonu. Boşken numaralı halka, tamamlanınca kurşun kalemle
/// doldurulmuş gibi koyu daire. Kilitli adımda soluk kilit.
struct AnswerBubble: View {
    let number: Int
    let isMarked: Bool
    let isLocked: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(isMarked ? AppTheme.Colors.neutral900 : Color.clear)
            Circle()
                .stroke(isMarked ? AppTheme.Colors.neutral900 : AppTheme.Colors.neutral500.opacity(0.6), lineWidth: 1)
            if isLocked && !isMarked {
                Image(systemName: "lock")
                    .font(.system(size: 10))
                    .foregroundStyle(AppTheme.textMuted)
            } else if !isMarked {
                Text("\(number)")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .frame(width: 28, height: 28)
        .accessibilityLabel(isMarked ? "Adım \(number) tamamlandı" : "Adım \(number)")
    }
}
