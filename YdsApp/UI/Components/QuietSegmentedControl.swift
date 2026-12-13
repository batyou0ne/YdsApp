import SwiftUI

/// Sade bölümlü seçici: gri zemin, seçili parça beyaz yüzey ve ince çizgi.
/// Alan seçiciyle (TrackSegmentedControl) aynı görünür; mod ve sekme seçimlerinde kullanılır.
public struct QuietSegmentedControl<Item: Hashable>: View {
    public let items: [Item]
    public let selected: Item
    public let title: (Item) -> String
    public let onSelect: (Item) -> Void

    public init(items: [Item], selected: Item, title: @escaping (Item) -> String, onSelect: @escaping (Item) -> Void) {
        self.items = items
        self.selected = selected
        self.title = title
        self.onSelect = onSelect
    }

    public var body: some View {
        HStack(spacing: 4) {
            ForEach(items, id: \.self) { item in
                let isSelected = item == selected
                Button {
                    onSelect(item)
                } label: {
                    Text(title(item))
                        .font(AppTheme.Typography.label)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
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
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(AppTheme.Colors.muted)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
