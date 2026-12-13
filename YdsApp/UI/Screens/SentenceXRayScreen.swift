import SwiftUI

/// İnteraktif Cümle Röntgeni (Sentence X-Ray) Ekranı
/// KURAL: Görünüm (View) içinde iş mantığı veya freemium hesabı bulunmaz; yalnızca `viewModel.state` gözlemlenir ve `viewModel.onEvent(...)` tetiklenir.
public struct SentenceXRayScreen: View {
    @ObservedObject private var viewModel: SentenceXRayViewModel

    public init(viewModel: SentenceXRayViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let state = viewModel.state
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerSection(state: state)

                if let toast = state.scoreToastMessageTr {
                    scoreToastBanner(message: toast)
                }

                trackFilterBar(state: state)

                if let item = state.currentItem {
                    sentenceProgressAndToggleBar(state: state, item: item)

                    VStack(alignment: .leading, spacing: 16) {
                        XRayTokenFlowView(
                            item: item,
                            isXRayActive: state.isXRayActive,
                            selectedSegmentId: state.selectedSegment?.id,
                            onSelectSegment: { segmentId in
                                viewModel.onEvent(.selectSegment(segmentId))
                            }
                        )
                    }
                    .padding(20)
                    .background(AppTheme.surfaceCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(
                                state.isXRayActive ? AppTheme.cyanMainSubject.opacity(0.55) : AppTheme.borderSubtle,
                                lineWidth: state.isXRayActive ? 1.5 : 1.0
                            )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    if state.isXRayActive {
                        skeletonSummaryCard(item: item)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))

                        if let selectedSegment = state.selectedSegment {
                            examLogicCoachingCard(segment: selectedSegment)
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                        }
                    }

                    fullTranslationSection(state: state, item: item)

                    navigationAndMasteryFooter(state: state)
                }
            }
            .padding(20)
            .animation(AppTheme.standardAnimation, value: state.isXRayActive)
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

    private func headerSection(state: SentenceXRayViewState) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ScreenHeader(
                title: "Cümle röntgeni",
                subtitle: "Uzun akademik cümlede yan cümlecikleri ayıkla, özne ve ana yüklemi bul",
                scoreText: state.formattedCurrentScore
            )

            HStack(spacing: 8) {
                Image(systemName: state.profile.subscriptionTier.isPro ? "infinity" : "clock")
                    .font(.system(size: 13))
                Text(state.freeXRayQuotaBadgeText)
                Spacer(minLength: 8)
                Text(state.progressPositionText)
            }
            .font(AppTheme.Typography.caption)
            .foregroundStyle(AppTheme.textSecondary)
        }
    }

    private func scoreToastBanner(message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.seal")
                .foregroundStyle(AppTheme.emeraldSuccess)
            Text(message)
                .font(.caption.weight(.medium))
                .foregroundStyle(AppTheme.textPrimary)
            Spacer()
        }
        .padding(12)
        .background(AppTheme.emeraldSuccess.opacity(0.18))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.emeraldSuccess.opacity(0.45), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func trackFilterBar(state: SentenceXRayViewState) -> some View {
        TrackSegmentedControl(
            selected: state.selectedTrack,
            isPro: state.profile.subscriptionTier.isPro
        ) { track in
            viewModel.onEvent(.selectTrack(track))
        }
    }

    private func sentenceProgressAndToggleBar(state: SentenceXRayViewState, item: SentenceXRayItem) -> some View {
        HStack {
            Text("Zorluk \(item.difficultyLevel)/5")
                .font(AppTheme.Typography.meta)
                .foregroundStyle(AppTheme.textMuted)

            Spacer()

            Button {
                viewModel.onEvent(.toggleXRayMode)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: state.isXRayActive ? "eye.slash" : "waveform.path.ecg")
                        .font(.system(size: 14))
                    Text(state.isXRayActive ? "Röntgeni kapat" : "Röntgeni aç")
                        .font(AppTheme.Typography.label)
                }
                .padding(.horizontal, 12)
                .frame(height: 36)
                .foregroundStyle(AppTheme.textPrimary)
                .background(state.isXRayActive ? AppTheme.Colors.muted : AppTheme.Colors.surface)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppTheme.borderSubtle, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
        }
    }

    private func skeletonSummaryCard(item: SentenceXRayItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "text.alignleft")
                        .foregroundStyle(AppTheme.amberMainVerb)
                    Text("Ana iskelet çevirisi (yan cümleciksiz)")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.amberMainVerb)
                }

                Spacer()

                HStack(spacing: 6) {
                    polarityCapsule(label: "Sol", polarity: item.clausePolarityLeft)
                    Image(systemName: "arrow.left.and.right")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                    polarityCapsule(label: "Sağ", polarity: item.clausePolarityRight)
                }
            }

            Text(item.skeletonSummaryTr)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(AppTheme.surfaceElevated)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppTheme.amberMainVerb.opacity(0.45), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func polarityCapsule(label: String, polarity: PolarityType) -> some View {
        let color: Color
        switch polarity {
        case .positive:
            color = AppTheme.emeraldSuccess
        case .negative:
            color = AppTheme.coralConjunction
        case .neutral:
            color = AppTheme.textSecondary
        }

        return Text("\(label): \(polarity.symbol)")
            .font(.system(size: 10, weight: .medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.20))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }

    private func examLogicCoachingCard(segment: SentenceSegment) -> some View {
        let roleColor = AppTheme.roleColor(for: segment.role)
        let tipText = segment.examLogicTipTr
            ?? "Bu parça cümlenin tamamlayıcı öğesidir. Çeviri sorularında önce özneyi ve ana yüklemi parçalarını eşleştir."

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "lightbulb")
                        .foregroundStyle(roleColor)
                    Text("Sınav mantığı ve şık eleme kısayolu")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(roleColor)
                }

                Spacer()

                Text(segment.role.titleTr)
                    .font(.caption2.weight(.medium))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(roleColor.opacity(0.18))
                    .foregroundStyle(roleColor)
                    .clipShape(Capsule())
            }

            Text("\"\(segment.text)\"")
                .font(.caption.weight(.medium))
                .foregroundStyle(AppTheme.textSecondary)

            Text(tipText)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.textPrimary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(AppTheme.surfaceCard)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(roleColor.opacity(0.55), lineWidth: 1.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func fullTranslationSection(state: SentenceXRayViewState, item: SentenceXRayItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                viewModel.onEvent(.toggleFullTranslation)
            } label: {
                HStack {
                    Image(systemName: "character.book.closed")
                        .foregroundStyle(AppTheme.purplePreposition)
                    Text(state.isTranslationVisible ? "Türkçe çeviriyi gizle" : "Türkçe çeviriyi göster")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    Image(systemName: state.isTranslationVisible ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .padding(16)
                .background(AppTheme.surfaceCard)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)

            if state.isTranslationVisible {
                Text(item.fullTranslationTr)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineSpacing(4)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.surfaceCard.opacity(0.75))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private func navigationAndMasteryFooter(state: SentenceXRayViewState) -> some View {
        VStack(spacing: 12) {
            Button {
                viewModel.onEvent(.markSentenceMastered)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: state.isCurrentSentenceMastered ? "checkmark.circle.fill" : "bolt.Badge.checkmark")
                    Text(
                        state.isCurrentSentenceMastered
                            ? "İskelet karnene işlendi · +0.08 puan"
                            : "İskeleti çözdüm · +0.08 puan"
                    )
                    .font(.subheadline.weight(.medium))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    state.isCurrentSentenceMastered
                        ? AppTheme.emeraldSuccess.opacity(0.22)
                        : AppTheme.emeraldSuccess
                )
                .foregroundStyle(state.isCurrentSentenceMastered ? AppTheme.emeraldSuccess : Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)

            HStack(spacing: 12) {
                Button {
                    viewModel.onEvent(.previousSentence)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                        Text("Önceki cümle")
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
                    viewModel.onEvent(.nextSentence)
                } label: {
                    HStack(spacing: 6) {
                        Text("Sonraki cümle")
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
}
