import SwiftUI

/// YÖKDİL alan kitapçığı seçici (Fen, Sağlık, Sosyal). Tüm ekranlarda aynı görünür:
/// gri bir zemin üzerinde seçili alan beyaz yüzey ve ince çizgiyle öne çıkar, kilitli alanlarda küçük kilit.
public struct TrackSegmentedControl: View {
    public let selected: AcademicTrack
    public let isPro: Bool
    public let onSelect: (AcademicTrack) -> Void

    public init(selected: AcademicTrack, isPro: Bool, onSelect: @escaping (AcademicTrack) -> Void) {
        self.selected = selected
        self.isPro = isPro
        self.onSelect = onSelect
    }

    public var body: some View {
        HStack(spacing: 4) {
            ForEach(AcademicTrack.yokdilTracks, id: \.self) { track in
                let isSelected = selected == track
                let isLocked = !isSelected && !isPro
                Button {
                    onSelect(track)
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
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isLocked ? "\(track.shortTitleTr), Pro" : track.shortTitleTr)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(AppTheme.Colors.muted)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
