import SwiftUI

/// 3 Boyutlu Kelime, Zorunlu Edat ve YÖKDİL İkizleri Kart Görünümü
/// KURAL: `card.isFullyLearned` yalnızca Domain modeli üzerinden okunur; 3 boyut (Anlam, Zorunlu Edat, YÖKDİL İkizi) ayrı ayrı rozetlerle gösterilir.
public struct Vocab3DCardView: View {
    public let card: Vocab3DCard
    public let onSelectDimensionQuiz: (VocabQuizDimension) -> Void
    public let onPronounce: ((String) -> Void)?

    public init(
        card: Vocab3DCard,
        onSelectDimensionQuiz: @escaping (VocabQuizDimension) -> Void,
        onPronounce: ((String) -> Void)? = nil
    ) {
        self.card = card
        self.onSelectDimensionQuiz = onSelectDimensionQuiz
        self.onPronounce = onPronounce
    }

    @ViewBuilder
    private func speakerButton(_ text: String, label: String) -> some View {
        if let onPronounce {
            Button { onPronounce(text) } label: {
                Image(systemName: "speaker.wave.2")
                    .font(.system(size: 16))
                    .foregroundStyle(AppTheme.textSecondary)
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            masteryDimensionRingsHeader

            headwordAndMandatoryPrepositionBanner

            dimensionOneMeaningCard

            dimensionTwoPrepositionCard

            dimensionThreeTwinsCard

            academicSentenceExampleCard

            examTipCard
        }
        .padding(20)
        .background(AppTheme.surfaceCard)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(
                    card.isFullyLearned ? AppTheme.emeraldSuccess.opacity(0.75) : AppTheme.borderSubtle,
                    lineWidth: card.isFullyLearned ? 2.0 : 1.0
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - 1. 3D Mastery Rings / Badges Header

    private var masteryDimensionRingsHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(card.track.titleTr)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(AppTheme.cyanMainSubject)

                Spacer()

                if card.isFullyLearned {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.seal")
                        Text("Tam öğrenildi · 3/3 boyut")
                    }
                    .font(.system(size: 10, weight: .medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(AppTheme.emeraldSuccess.opacity(0.22))
                    .foregroundStyle(AppTheme.emeraldSuccess)
                    .clipShape(Capsule())
                } else {
                    Text("\(card.masteryProgress.masteredDimensionCount)/3 boyut doğrulandı")
                        .font(.system(size: 10, weight: .medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(AppTheme.amberMainVerb.opacity(0.18))
                        .foregroundStyle(AppTheme.amberMainVerb)
                        .clipShape(Capsule())
                }
            }

            HStack(spacing: 8) {
                dimensionStatusBadge(
                    title: "1. Anlam",
                    isMastered: card.masteryProgress.isMeaningMastered,
                    accentColor: AppTheme.cyanMainSubject,
                    dimension: .meaning
                )

                dimensionStatusBadge(
                    title: "2. Edat (\(card.mandatoryPreposition.lowercased()))",
                    isMastered: card.masteryProgress.isPrepositionMastered,
                    accentColor: AppTheme.purplePreposition,
                    dimension: .preposition
                )

                dimensionStatusBadge(
                    title: "3. Eş anlam",
                    isMastered: card.masteryProgress.isSynonymMastered,
                    accentColor: AppTheme.amberMainVerb,
                    dimension: .synonym
                )
            }
        }
    }

    private func dimensionStatusBadge(
        title: String,
        isMastered: Bool,
        accentColor: Color,
        dimension: VocabQuizDimension
    ) -> some View {
        Button {
            onSelectDimensionQuiz(dimension)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: isMastered ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(isMastered ? AppTheme.emeraldSuccess : accentColor)

                Text(title)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(isMastered ? AppTheme.emeraldSuccess : AppTheme.textPrimary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .padding(.horizontal, 6)
            .background(
                (isMastered ? AppTheme.emeraldSuccess : accentColor)
                    .opacity(0.14)
            )
            .overlay(
                Capsule()
                    .stroke(
                        (isMastered ? AppTheme.emeraldSuccess : accentColor).opacity(0.45),
                        lineWidth: 1
                    )
            )
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - 2. Headword + Mandatory Preposition Highlight

    private var headwordAndMandatoryPrepositionBanner: some View {
        HStack(alignment: .center, spacing: 10) {
            Text(card.headword)
                .font(.system(size: 28, weight: .regular, design: .serif).monospacedDigit())
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .layoutPriority(1)

            speakerButton(card.headword, label: "\(card.headword) kelimesini dinle")

            Text(card.mandatoryPreposition.lowercased())
                .font(.system(size: 18, weight: .medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(AppTheme.purplePreposition.opacity(0.26))
                .foregroundStyle(AppTheme.purplePreposition)
                .overlay(
                    Capsule()
                        .stroke(AppTheme.purplePreposition, lineWidth: 1.5)
                )
                .clipShape(Capsule())

            Spacer()

            Text(card.partOfSpeech)
                .font(.caption2.weight(.medium))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(AppTheme.surfaceElevated)
                .foregroundStyle(AppTheme.textSecondary)
                .clipShape(Capsule())
        }
        .padding(16)
        .background(AppTheme.backgroundDark.opacity(0.65))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - 3. Dimension 1: Academic Meaning

    private var dimensionOneMeaningCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("1. boyut · akademik anlam")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(AppTheme.cyanMainSubject)
                Spacer()
                if card.masteryProgress.isMeaningMastered {
                    Text("Doğrulandı")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(AppTheme.emeraldSuccess)
                }
            }

            Text(card.academicMeaningTr)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.textPrimary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.cyanMainSubject.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.cyanMainSubject.opacity(0.35), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - 4. Dimension 2: Mandatory Preposition Trigger

    private var dimensionTwoPrepositionCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("2. boyut · edat kalıbı")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(AppTheme.purplePreposition)
                Text("Sınavda boşluktan hemen sonra '\(card.mandatoryPreposition.lowercased())' edatı aranır.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer()

            Text("\(card.headword) + \(card.mandatoryPreposition.lowercased())")
                .font(.caption.weight(.medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(AppTheme.purplePreposition.opacity(0.22))
                .foregroundStyle(AppTheme.purplePreposition)
                .clipShape(Capsule())
        }
        .padding(16)
        .background(AppTheme.purplePreposition.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.purplePreposition.opacity(0.35), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - 5. Dimension 3: YDS Twins (Synonyms)

    private var dimensionThreeTwinsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("3. boyut · eş anlam")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(AppTheme.amberMainVerb)
                Spacer()
                if card.masteryProgress.isSynonymMastered {
                    Text("Doğrulandı")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(AppTheme.emeraldSuccess)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(card.ydsTwins, id: \.self) { twin in
                        HStack(spacing: 4) {
                            Image(systemName: "equal.circle")
                                .font(.caption2)
                            Text(twin)
                                .font(.caption.weight(.medium))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AppTheme.amberMainVerb.opacity(0.18))
                        .foregroundStyle(AppTheme.amberMainVerb)
                        .overlay(
                            Capsule()
                                .stroke(AppTheme.amberMainVerb.opacity(0.45), lineWidth: 1)
                        )
                        .clipShape(Capsule())
                    }
                }
            }
        }
        .padding(16)
        .background(AppTheme.amberMainVerb.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.amberMainVerb.opacity(0.35), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - 6. Academic Sentence Example

    private var academicSentenceExampleCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Sınav cümlesi örneği")
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                speakerButton(card.examExampleSentenceEn, label: "Örnek cümleyi dinle")
            }

            Text(card.examExampleSentenceEn)
                .font(.system(.subheadline, design: .serif).weight(.medium))
                .foregroundStyle(AppTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Text(card.examExampleSentenceTr)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.backgroundDark.opacity(0.55))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - 7. Exam Shortcut Tip

    private var examTipCard: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "bolt.Badge.clock.fill")
                .font(.subheadline)
                .foregroundStyle(AppTheme.emeraldSuccess)

            VStack(alignment: .leading, spacing: 4) {
                Text("Sınav tuzağı ve kısayol")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(AppTheme.emeraldSuccess)
                Text(card.examTipTr)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.emeraldSuccess.opacity(0.12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.emeraldSuccess.opacity(0.35), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
