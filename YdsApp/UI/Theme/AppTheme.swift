import SwiftUI

// MARK: - Color Hex Initializer
public extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Design Tokens
// Yön: sakin, kesin, biraz akademik. Dünya: sınav kâğıdı, optik form ve kütüphane masası.
// Yüzeyler sıcak-nötr kâğıt tonlarında kalır; renk yalnızca yosun yeşili vurguda ve puan göstergesinde.
public enum AppTheme {

    // MARK: Renkler
    public enum Colors {
        // Yüzeyler (sıcak-nötr rampa)
        public static let appBackground = Color(hex: "F7F6F2")        // Sayfa zemini: kâğıt
        public static let surface = Color(hex: "FFFFFF")              // Kartlar
        public static let muted = Color(hex: "EFEEE8")                // Yükseltilmiş yüzey: seçili satır, iz, girdi
        public static let presentation = Color(hex: "E4E2DB")

        // Vurgu: yosun yeşili (markanın yeşili, beyaz metinle 4.5:1 üstü kontrast)
        public static let primary500 = Color(hex: "5A7A1E")           // Birincil aksiyon dolgusu, seçim, gösterge yayı
        public static let primary400 = Color(hex: "5A7A1E")           // Eski gradyan ucu: artık düz renk
        public static let primary300 = Color(hex: "5A7A1E")
        public static let primary100 = Color(hex: "EAEEDD")           // Vurgunun çok açık zemini (az kullan)
        public static let primary700 = Color(hex: "46601A")           // Vurgu metin olarak

        // Metin rolleri
        public static let neutral900 = Color(hex: "1C1B18")           // Birincil metin
        public static let neutral700 = Color(hex: "4F4C45")           // İkincil metin
        public static let neutral500 = Color(hex: "75716A")           // Soluk metin, ikonlar, meta
        public static let neutral300 = Color(hex: "DCDAD3")           // Ayırıcı / kılçık çizgi
        public static let neutral100 = Color(hex: "F2F1EC")           // İlerleme izi

        public static let textOnPrimary = Color(hex: "FFFFFF")
        public static let textOnDark = Color(hex: "FFFFFF")

        // Anlamsal renkler (paletin içinde kalacak kadar yumuşatılmış)
        public static let success = Color(hex: "2F7D45")
        public static let error = Color(hex: "C4473B")
        public static let warning = Color(hex: "A86B12")
    }

    // MARK: Tipografi
    // Arayüz SF Pro; büyük puan ve sayfa başlıkları New York (sınav kâğıdı hissi).
    // Hiyerarşi boyut ve renkle kurulur, ağırlıkla değil (400–500, nadiren 600).
    public enum Typography {
        public static let display = Font.system(size: 28, weight: .medium, design: .serif)
        public static let titleLarge = Font.system(size: 20, weight: .medium)
        public static let titleMedium = Font.system(size: 17, weight: .medium)
        public static let bodyLarge = Font.system(size: 16, weight: .medium)
        public static let bodyMedium = Font.system(size: 14, weight: .regular)
        public static let label = Font.system(size: 13, weight: .medium)
        public static let caption = Font.system(size: 12, weight: .regular)
        public static let numeric = Font.system(size: 20, weight: .medium).monospacedDigit()
        /// Meta ve küçük sayılar: tablo rakamlı küçük yazı
        public static let meta = Font.system(size: 12, weight: .regular).monospacedDigit()
    }

    // MARK: Boşluk, Radius, Gölgeler (4px ızgara)
    public enum Spacing {
        public static let xs: CGFloat = 4
        public static let sm: CGFloat = 8
        public static let md: CGFloat = 12
        public static let base: CGFloat = 16
        public static let lg: CGFloat = 20
        public static let screenPadding: CGFloat = 20
        public static let xl: CGFloat = 32
    }

    public enum Radius {
        public static let pill: CGFloat = 999
        public static let card: CGFloat = 16
        public static let banner: CGFloat = 20
        public static let chip: CGFloat = 10
        public static let input: CGFloat = 10
        public static let sheet: CGFloat = 24
        public static let stepper: CGFloat = 10
    }

    public enum Shadows {
        public static let soft = ShadowConfig(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
        public static let float = ShadowConfig(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 8)
        public static let card = ShadowConfig(color: Color.black.opacity(0.04), radius: 2, x: 0, y: 1)
    }

    public struct ShadowConfig {
        public let color: Color
        public let radius: CGFloat
        public let x: CGFloat
        public let y: CGFloat
    }

    // MARK: Dolgular
    // Renkten renge gradyan yok: eski gradyan adları düz vurgu rengine bağlı kalır.
    public static let bannerGradient = LinearGradient(
        colors: [Colors.primary500, Colors.primary500],
        startPoint: .top,
        endPoint: .bottom
    )

    public static let primaryActionGradient = LinearGradient(
        colors: [Colors.primary500, Colors.primary500],
        startPoint: .top,
        endPoint: .bottom
    )

    public static let softCardGradient = LinearGradient(
        colors: [Colors.surface, Colors.surface],
        startPoint: .top,
        endPoint: .bottom
    )

    // MARK: Hareket: tek eğri cubic-bezier(0.22, 1, 0.36, 1)
    public static let standardAnimation = Animation.timingCurve(0.22, 1, 0.36, 1, duration: 0.3)
    public static let quickAnimation = Animation.timingCurve(0.22, 1, 0.36, 1, duration: 0.16)
    public static let pillTransitionAnimation = Animation.timingCurve(0.22, 1, 0.36, 1, duration: 0.2)

    // MARK: - Geriye Dönük Uyumluluk (Legacy Screen & Seed Aliases)
    public static let backgroundDark = Colors.appBackground
    public static let surfaceCard = Colors.surface
    public static let surfaceElevated = Colors.muted
    /// Kılçık çizgi: birincil metnin %8'i
    public static let borderSubtle = Colors.neutral900.opacity(0.08)

    /// Eski "zümrüt" vurgu: artık tek vurgunun metin tonu (ikinci bir yeşil olmasın)
    public static let emeraldSuccess = Colors.primary700
    public static let amberMainVerb = Colors.warning
    public static let coralConjunction = Colors.error
    public static let cyanMainSubject = Colors.primary700
    /// Edat kalıbı rengi: mürekkep mavisi (eski mor yerine)
    public static let purplePreposition = Color(hex: "41628F")
    public static let proGold = Colors.primary500

    public static let textPrimary = Colors.neutral900
    public static let textSecondary = Colors.neutral700
    public static let textMuted = Colors.neutral500

    public static let proCrownGradient = bannerGradient

    public static func roleColor(for role: SegmentRole) -> Color {
        switch role {
        case .mainSubject:
            return Colors.primary700
        case .mainVerb:
            return Colors.warning
        case .conjunction:
            return Colors.error
        case .prepositionTrigger:
            return purplePreposition
        case .nonEssentialClause:
            return textSecondary
        case .standard:
            return textPrimary
        }
    }

    public static func clueColor(for clueType: ClueHighlightType) -> Color {
        switch clueType {
        case .mainVerb:
            return Colors.warning
        case .conjunction:
            return Colors.error
        case .pronounReference:
            return Colors.primary700
        case .topicShift:
            return Colors.error
        case .prepositionTrigger:
            return purplePreposition
        }
    }
}

// MARK: - View Shadow & Press Extension
public extension View {
    func glowShadow(_ config: AppTheme.ShadowConfig) -> some View {
        self.shadow(color: config.color, radius: config.radius, x: config.x, y: config.y)
    }

    func bouncyPressEffect() -> some View {
        self.buttonStyle(BouncyPressButtonStyle())
    }
}

public struct BouncyPressButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1.0)
            .opacity(configuration.isPressed && reduceMotion ? 0.85 : 1.0)
            .animation(AppTheme.quickAnimation, value: configuration.isPressed)
    }
}

// MARK: - Hareket (tek eğri: AppTheme.standardAnimation / quickAnimation)

public extension View {
    /// Giriş/çıkış: opaklık + 8 pt yükselme. "Hareketi azalt" açıksa yalnızca opaklık.
    func riseTransition() -> some View {
        modifier(RiseTransitionModifier())
    }

    /// Sayı değişince rakamlar yerinde döner (puan, sayaç). "Hareketi azalt" açıksa anında değişir.
    func numericChange<V: Equatable>(_ value: V) -> some View {
        modifier(NumericChangeModifier(value: value))
    }
}

private struct RiseTransitionModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func body(content: Content) -> some View {
        content.transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 8)))
    }
}

private struct NumericChangeModifier<V: Equatable>: ViewModifier {
    let value: V
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func body(content: Content) -> some View {
        content
            .contentTransition(reduceMotion ? .identity : .numericText())
            .animation(reduceMotion ? nil : AppTheme.standardAnimation, value: value)
    }
}
