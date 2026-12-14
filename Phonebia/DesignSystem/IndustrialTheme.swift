import SwiftUI
import UIKit

public enum IndustrialTheme {
    // MARK: - Unified Darkroom Surfaces & Inks (Synced to CinemaTheme)
    public static let background = CinemaTheme.cinemaObsidian
    public static let surface = CinemaTheme.celluloidSurface
    public static let elevatedSurface = CinemaTheme.elevatedReel
    public static let hairline = CinemaTheme.hairline
    public static let inkPrimary = CinemaTheme.ivoryInk
    public static let inkSecondary = CinemaTheme.silverHalideSecondary

    // MARK: - Restrained Signal Accents
    public static let signalOrange = CinemaTheme.kodakGold
    public static let alertCrimson = CinemaTheme.safelightRed
    public static let safeEmerald = CinemaTheme.patinaGreen
    public static let cautionAmber = CinemaTheme.kodakGold
    public static let silentCyan = CinemaTheme.patinaGreen

    public static func color(fromHex hex: String) -> Color {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (255, 59, 29)
        }
        return Color(red: Double(r) / 255.0, green: Double(g) / 255.0, blue: Double(b) / 255.0)
    }

    // MARK: - Typography
    public static func mono(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        CinemaTheme.numeric(size, weight: weight)
    }

    public static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        CinemaTheme.body(size, weight: weight)
    }
}

// MARK: - Hardware Card & Controls

public struct HardwareCard<Content: View>: View {
    private let padding: CGFloat
    private let borderColor: Color
    private let content: () -> Content

    public init(
        padding: CGFloat = 16,
        borderColor: Color = IndustrialTheme.hairline,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.padding = padding
        self.borderColor = borderColor
        self.content = content
    }

    public var body: some View {
        content()
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(IndustrialTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 0.6)
            )
    }
}

public struct SectionHeaderTag: View {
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

public struct TactileButtonStyle: ButtonStyle {
    public let fill: Color
    public let foreground: Color

    public init(
        fill: Color = IndustrialTheme.signalOrange,
        foreground: Color = .white
    ) {
        self.fill = fill
        self.foreground = foreground
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .bold, design: .rounded))
            .foregroundStyle(foreground)
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(fill.opacity(configuration.isPressed ? 0.85 : 1.0))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.75), value: configuration.isPressed)
    }
}

// MARK: - Precision Vernier Gauge & Oscilloscope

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
        accentColor: Color = IndustrialTheme.silentCyan,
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
            // Outer precision tick ring
            ForEach(0..<48, id: \.self) { index in
                let isMajor = index % 4 == 0
                Rectangle()
                    .fill(Double(index) / 48.0 <= progress ? accentColor : IndustrialTheme.hairline)
                    .frame(width: isMajor ? 2.2 : 1.2, height: isMajor ? 11 : 6)
                    .offset(y: -(size / 2) + 8)
                    .rotationEffect(.degrees(Double(index) * (360.0 / 48.0)))
            }

            Circle()
                .stroke(IndustrialTheme.hairline, lineWidth: 5)
                .frame(width: size - 34, height: size - 34)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    accentColor,
                    style: StrokeStyle(lineWidth: 5, lineCap: .round)
                )
                .frame(width: size - 34, height: size - 34)
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.2), value: progress)

            VStack(spacing: 4) {
                Text(centerValue)
                    .font(IndustrialTheme.mono(32, weight: .bold))
                    .foregroundStyle(IndustrialTheme.inkPrimary)
                    .contentTransition(.numericText())
                Text(centerCaption)
                    .font(IndustrialTheme.mono(10, weight: .semibold))
                    .foregroundStyle(IndustrialTheme.inkSecondary)
                    .tracking(1.1)
            }
        }
        .frame(width: size, height: size)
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
        color: Color = IndustrialTheme.signalOrange,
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
                        .fill(amp > 0.68 ? IndustrialTheme.signalOrange : color)
                        .frame(maxWidth: .infinity)
                        .frame(height: max(4, amp * 42))
                }
            }
            .frame(height: 44)
        }
    }
}

public struct HazardStripesView: View {
    public let primary: Color
    public let secondary: Color

    public init(primary: Color = IndustrialTheme.signalOrange, secondary: Color = Color.black) {
        self.primary = primary
        self.secondary = secondary
    }

    public var body: some View {
        Canvas { context, size in
            let stripeWidth: CGFloat = 14
            let step = stripeWidth * 2
            var x: CGFloat = -size.height
            while x < size.width + size.height {
                var path = Path()
                path.move(to: CGPoint(x: x, y: size.height))
                path.addLine(to: CGPoint(x: x + stripeWidth, y: size.height))
                path.addLine(to: CGPoint(x: x + stripeWidth + size.height, y: 0))
                path.addLine(to: CGPoint(x: x + size.height, y: 0))
                path.closeSubpath()
                context.fill(path, with: .color(primary))
                x += step
            }
        }
        .background(secondary)
        .clipped()
    }
}
