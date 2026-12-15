import SwiftUI
import UIKit

public enum CinemaTheme {
    // MARK: - Editorial Darkroom Palette (Private Cinematheque × Leica M)
    public static let cinemaObsidian = Color(red: 0.043, green: 0.043, blue: 0.039)        // #0B0B0A
    public static let celluloidSurface = Color(red: 0.082, green: 0.078, blue: 0.071)      // #151412
    public static let elevatedReel = Color(red: 0.122, green: 0.114, blue: 0.102)          // #1F1D1A

    public static let ivoryInk = Color(red: 0.949, green: 0.925, blue: 0.882)              // #F2ECE1
    public static let silverHalideSecondary = Color(red: 0.608, green: 0.584, blue: 0.549) // #9B958C

    // Restrained Leica Brass & Darkroom Signals
    public static let kodakGold = Color(red: 0.851, green: 0.655, blue: 0.290)             // #D9A74A
    public static let safelightRed = Color(red: 0.878, green: 0.271, blue: 0.220)          // #E04538
    public static let patinaGreen = Color(red: 0.408, green: 0.651, blue: 0.569)           // #68A691

    // Legacy tokens kept restrained for source compatibility
    public static let tealAccent = patinaGreen
    public static let orangeAccent = Color(red: 0.788, green: 0.529, blue: 0.231)          // #C9873B
    public static let hazardAmber = kodakGold

    // Neutral subtle rule — never tinted yellow
    public static let hairline = Color.white.opacity(0.11)

    // Bundled OFL Editorial Serif (Noto Serif TC subsets)
    public static let editorialSerifFontNameMedium = "NotoSerifTC-Medium"
    public static let editorialSerifFontNameBold = "NotoSerifTC-Bold"

    public static func color(fromHex hex: String) -> Color {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (217, 167, 74)
        }
        return Color(red: Double(r) / 255.0, green: Double(g) / 255.0, blue: Double(b) / 255.0)
    }

    // MARK: - Semantic Editorial Typography

    /// Bundled Noto Serif TC for movie titles, posters, pledges, and poetic headlines.
    public static func editorialSerif(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        let name = (weight == .bold || weight == .heavy || weight == .black || weight == .semibold)
            ? editorialSerifFontNameBold
            : editorialSerifFontNameMedium
        if UIFont(name: name, size: size) != nil {
            return .custom(name, size: size)
        }
        return .system(size: size, weight: weight, design: .serif)
    }

    /// Compressed SF Pro hero timer & condensed poster billing numerals.
    public static func heroDisplay(_ size: CGFloat, weight: Font.Weight = .light) -> Font {
        .system(size: size, weight: weight)
            .width(.compressed)
            .monospacedDigit()
    }

    /// Crisp PingFang TC UI body text & Chinese controls.
    public static func body(_ size: CGFloat = 15, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }

    /// Tabular numeric readouts (avoid monospaced Chinese distortion).
    public static func numeric(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight)
            .monospacedDigit()
    }

    /// Uppercase ASCII telemetry / eyebrow codes ONLY (ISO 400, TAKE 01, REEL).
    public static func eyebrow(_ size: CGFloat = 10, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    // MARK: - Compatibility Aliases
    public static func serif(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        editorialSerif(size, weight: weight)
    }

    public static func rounded(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        body(size, weight: weight)
    }

    public static func mono(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        eyebrow(size, weight: weight)
    }
}

// MARK: - Editorial Darkroom Components

public struct EditorialRule: View {
    public var opacity: Double = 0.11

    public init(opacity: Double = 0.11) {
        self.opacity = opacity
    }

    public var body: some View {
        Rectangle()
            .fill(Color.white.opacity(opacity))
            .frame(height: 0.5)
    }
}

public struct EditorialSectionHeader: View {
    public let code: String
    public let title: String
    public var trailing: String? = nil

    public init(_ code: String, title: String, trailing: String? = nil) {
        self.code = code
        self.title = title
        self.trailing = trailing
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(code.uppercased())
                    .font(CinemaTheme.eyebrow(10, weight: .semibold))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    .tracking(1.6)
                Spacer()
                if let trailing {
                    Text(trailing)
                        .font(CinemaTheme.numeric(11, weight: .medium))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                }
            }
            if !title.isEmpty {
                Text(title)
                    .font(CinemaTheme.body(17, weight: .semibold))
                    .foregroundStyle(CinemaTheme.ivoryInk)
            }
        }
    }
}

public struct EditorialUnderlineTabs<Item: Identifiable & Hashable>: View where Item: RawRepresentable, Item.RawValue == String {
    public let items: [Item]
    @Binding public var selection: Item
    public var accentColor: Color

    public init(
        items: [Item],
        selection: Binding<Item>,
        accentColor: Color = CinemaTheme.kodakGold
    ) {
        self.items = items
        self._selection = selection
        self.accentColor = accentColor
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(items) { item in
                    let isSelected = selection == item
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        withAnimation(.easeInOut(duration: 0.18)) {
                            selection = item
                        }
                    } label: {
                        VStack(spacing: 8) {
                            Text(item.rawValue)
                                .font(CinemaTheme.body(13, weight: isSelected ? .semibold : .regular))
                                .foregroundStyle(isSelected ? CinemaTheme.ivoryInk : CinemaTheme.silverHalideSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                            Rectangle()
                                .fill(isSelected ? accentColor : Color.clear)
                                .frame(height: 1.5)
                        }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            EditorialRule()
        }
    }
}

public struct CelluloidCard<Content: View>: View {
    private let padding: CGFloat
    private let borderColor: Color
    private let backgroundColor: Color
    private let content: () -> Content

    public init(
        padding: CGFloat = 16,
        borderColor: Color = CinemaTheme.hairline,
        backgroundColor: Color = CinemaTheme.celluloidSurface,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.padding = padding
        self.borderColor = borderColor
        self.backgroundColor = backgroundColor
        self.content = content
    }

    public var body: some View {
        content()
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(backgroundColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 0.6)
            )
    }
}

public struct ReelSectionHeader: View {
    public let code: String
    public let title: String
    public var trailing: String? = nil

    public init(_ code: String, title: String, trailing: String? = nil) {
        self.code = code
        self.title = title
        self.trailing = trailing
    }

    public var body: some View {
        EditorialSectionHeader(code, title: title, trailing: trailing)
    }
}

public struct CinemaActionButtonStyle: ButtonStyle {
    public let fill: Color
    public let foreground: Color

    public init(
        fill: Color = CinemaTheme.kodakGold,
        foreground: Color = CinemaTheme.cinemaObsidian
    ) {
        self.fill = fill
        self.foreground = foreground
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(CinemaTheme.body(15, weight: .semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(fill.opacity(configuration.isPressed ? 0.85 : 1.0))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(CinemaTheme.ivoryInk.opacity(0.12), lineWidth: 0.6)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

public struct MonitoredAppMonogramBadge: View {
    public let name: String
    public let isEnabled: Bool

    public init(name: String, isEnabled: Bool) {
        self.name = name
        self.isEnabled = isEnabled
    }

    private var monogram: String {
        let lower = name.lowercased()
        if lower.contains("facebook") { return "FB" }
        if lower.contains("instagram") { return "IG" }
        if lower.contains("youtube") { return "YT" }
        if lower.contains("tiktok") { return "TT" }
        if lower.contains("threads") { return "TH" }
        if lower.contains("line") { return "LN" }
        if lower.contains("discord") { return "DC" }
        if lower.contains("reddit") { return "RD" }
        if lower.contains("netflix") { return "NF" }
        if lower.contains("twitter") || lower == "x" { return "X" }
        let stripped = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return String(stripped.prefix(2)).uppercased()
    }

    public var body: some View {
        Text(monogram)
            .font(CinemaTheme.eyebrow(12, weight: .bold))
            .foregroundStyle(isEnabled ? CinemaTheme.ivoryInk : CinemaTheme.silverHalideSecondary)
            .frame(width: 34, height: 34)
            .background(CinemaTheme.elevatedReel)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(
                        isEnabled ? CinemaTheme.kodakGold.opacity(0.42) : CinemaTheme.hairline,
                        lineWidth: 0.7
                    )
            )
    }
}

public struct SprocketRailView: View {
    public var holeColor: Color = CinemaTheme.cinemaObsidian
    public var railColor: Color = CinemaTheme.elevatedReel

    public init(
        holeColor: Color = CinemaTheme.cinemaObsidian,
        railColor: Color = CinemaTheme.elevatedReel
    ) {
        self.holeColor = holeColor
        self.railColor = railColor
    }

    public var body: some View {
        Canvas { context, size in
            context.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .color(railColor)
            )
            let holeWidth: CGFloat = 9
            let holeHeight: CGFloat = 5.5
            let spacing: CGFloat = 17
            let y = (size.height - holeHeight) / 2
            var x: CGFloat = 6
            while x + holeWidth <= size.width - 4 {
                let rect = CGRect(x: x, y: y, width: holeWidth, height: holeHeight)
                let rounded = Path(roundedRect: rect, cornerRadius: 1.5)
                context.fill(rounded, with: .color(holeColor))
                context.stroke(rounded, with: .color(Color.white.opacity(0.10)), lineWidth: 0.5)
                x += spacing
            }
        }
        .frame(height: 12)
        .clipShape(RoundedRectangle(cornerRadius: 2))
    }
}

public struct ViewfinderCornerBrackets: View {
    public var color: Color = CinemaTheme.kodakGold.opacity(0.55)
    public var length: CGFloat = 14
    public var lineWidth: CGFloat = 1.2

    public init(
        color: Color = CinemaTheme.kodakGold.opacity(0.55),
        length: CGFloat = 14,
        lineWidth: CGFloat = 1.2
    ) {
        self.color = color
        self.length = length
        self.lineWidth = lineWidth
    }

    public var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let l = min(length, min(w, h) / 3)
            Path { path in
                path.move(to: CGPoint(x: 0, y: l))
                path.addLine(to: .zero)
                path.addLine(to: CGPoint(x: l, y: 0))

                path.move(to: CGPoint(x: w - l, y: 0))
                path.addLine(to: CGPoint(x: w, y: 0))
                path.addLine(to: CGPoint(x: w, y: l))

                path.move(to: CGPoint(x: 0, y: h - l))
                path.addLine(to: CGPoint(x: 0, y: h))
                path.addLine(to: CGPoint(x: l, y: h))

                path.move(to: CGPoint(x: w - l, y: h))
                path.addLine(to: CGPoint(x: w, y: h))
                path.addLine(to: CGPoint(x: w, y: h - l))
            }
            .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .square, lineJoin: .miter))
        }
        .allowsHitTesting(false)
    }
}

// MARK: - iOS 26 Liquid Glass Scroll Edge Safety

public extension View {
    @ViewBuilder
    func cinemaScrollEdgeSafe() -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            self
                .scrollEdgeEffectStyle(.soft, for: .bottom)
                .safeAreaPadding(.bottom, 24)
        } else {
            self.safeAreaPadding(.bottom, 24)
        }
        #else
        self.safeAreaPadding(.bottom, 24)
        #endif
    }
}

// MARK: - Cinema Telemetry & Acoustic Components

public struct StatusLED: View {
    public let color: Color
    public let pulsing: Bool
    public var size: CGFloat = 8

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(color: Color, pulsing: Bool = true, size: CGFloat = 8) {
        self.color = color
        self.pulsing = pulsing
        self.size = size
    }

    public var body: some View {
        ZStack {
            if pulsing && !reduceMotion {
                TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    let wave = 0.5 + 0.5 * sin(t * (.pi / 1.1))
                    let scale = 0.78 + 0.44 * wave
                    let opacity = 0.62 - 0.44 * wave
                    Circle()
                        .fill(color.opacity(opacity))
                        .frame(width: size * 2.1, height: size * 2.1)
                        .scaleEffect(scale)
                }
            } else if pulsing {
                Circle()
                    .fill(color.opacity(0.30))
                    .frame(width: size * 2.1, height: size * 2.1)
            }
            Circle()
                .fill(color)
                .frame(width: size, height: size)
                .shadow(color: color.opacity(0.6), radius: 4)
        }
        .frame(width: size * 2.4, height: size * 2.4)
    }
}

public struct OscilloscopeView: View {
    public let level: Float
    public let barCount: Int
    public let color: Color
    public let active: Bool

    public init(
        level: Float,
        barCount: Int = 28,
        color: Color = CinemaTheme.kodakGold,
        active: Bool = true
    ) {
        self.level = level
        self.barCount = barCount
        self.color = color
        self.active = active
    }

    public var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            HStack(alignment: .center, spacing: 3) {
                ForEach(0..<barCount, id: \.self) { idx in
                    let normX = Double(idx) / Double(max(1, barCount - 1))
                    let envelope = sin(normX * .pi)
                    let wave = abs(sin(time * 9.0 + Double(idx) * 0.55)) * 0.55
                        + abs(cos(time * 5.2 - Double(idx) * 0.3)) * 0.45
                    let amp = active ? max(0.14, Double(level) * wave * (0.4 + 0.6 * envelope)) : 0.12
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(amp > 0.68 ? CinemaTheme.kodakGold : color)
                        .frame(maxWidth: .infinity)
                        .frame(height: max(4, amp * 42))
                }
            }
            .frame(height: 44)
        }
    }
}

public struct VernierDialView: View {
    public let progress: Double
    public let centerValue: String
    public let centerCaption: String
    public let accentColor: Color
    public var size: CGFloat = 176

    public init(
        progress: Double,
        centerValue: String,
        centerCaption: String,
        accentColor: Color = CinemaTheme.patinaGreen,
        size: CGFloat = 176
    ) {
        self.progress = max(0.0, min(1.0, progress))
        self.centerValue = centerValue
        self.centerCaption = centerCaption
        self.accentColor = accentColor
        self.size = size
    }

    public var body: some View {
        ZStack {
            ForEach(0..<48, id: \.self) { index in
                let isMajor = index % 4 == 0
                Rectangle()
                    .fill(Double(index) / 48.0 <= progress ? accentColor : CinemaTheme.hairline)
                    .frame(width: isMajor ? 2.0 : 1.0, height: isMajor ? 10 : 5)
                    .offset(y: -(size / 2) + 8)
                    .rotationEffect(.degrees(Double(index) * (360.0 / 48.0)))
            }

            Circle()
                .stroke(CinemaTheme.hairline, lineWidth: 4.5)
                .frame(width: size - 34, height: size - 34)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    accentColor,
                    style: StrokeStyle(lineWidth: 4.5, lineCap: .round)
                )
                .frame(width: size - 34, height: size - 34)
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.2), value: progress)

            VStack(spacing: 4) {
                Text(centerValue)
                    .font(CinemaTheme.heroDisplay(34, weight: .regular))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                    .contentTransition(.numericText())
                Text(centerCaption)
                    .font(CinemaTheme.eyebrow(10, weight: .semibold))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    .tracking(1.2)
            }
        }
        .frame(width: size, height: size)
    }
}
