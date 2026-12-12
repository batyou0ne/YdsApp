import SwiftUI

/// Deneme puanlarını 0–100 ölçeğinde gösteren küçük çizgi grafik.
struct ScoreSparkline: View {
    let scores: [Double]

    var body: some View {
        GeometryReader { proxy in
            let points = normalizedPoints(in: proxy.size)
            ZStack {
                Path { path in
                    guard let first = points.first else { return }
                    path.move(to: first)
                    for point in points.dropFirst() { path.addLine(to: point) }
                }
                .stroke(AppTheme.Colors.primary500, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))

                if let last = points.last {
                    Circle()
                        .fill(AppTheme.Colors.primary500)
                        .frame(width: 7, height: 7)
                        .position(last)
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Deneme puan trendi")
        .accessibilityValue(scores.map { String(format: "%.2f", $0) }.joined(separator: ", "))
    }

    private func normalizedPoints(in size: CGSize) -> [CGPoint] {
        guard !scores.isEmpty else { return [] }
        // Dar aralıkta bile eğim okunabilsin diye min/max'a göre ölçekle (en az 10 puanlık pencere).
        let low = max(0, (scores.min() ?? 0) - 5)
        let high = min(100, max((scores.max() ?? 100) + 5, low + 10))
        let span = max(high - low, 1)
        let stepX = scores.count > 1 ? size.width / CGFloat(scores.count - 1) : 0
        return scores.enumerated().map { index, score in
            let x = scores.count > 1 ? CGFloat(index) * stepX : size.width / 2
            let y = size.height * (1 - CGFloat((score - low) / span))
            return CGPoint(x: x, y: y)
        }
    }
}
