import SwiftUI
import UIKit

public enum IndustrialTheme {
    // MARK: - Adaptive Surfaces & Inks
    public static let background = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.055, green: 0.059, blue: 0.067, alpha: 1.0) // #0E0F11 Matte Obsidian
            : UIColor(red: 0.949, green: 0.945, blue: 0.925, alpha: 1.0) // #F2F1EC Warm Alabaster
    })

    public static let surface = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.090, green: 0.098, blue: 0.114, alpha: 1.0) // #17191D
            : UIColor(red: 1.000, green: 1.000, blue: 0.992, alpha: 1.0) // #FFFFFD
    })

    public static let elevatedSurface = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.125, green: 0.137, blue: 0.161, alpha: 1.0) // #202329
            : UIColor(red: 0.914, green: 0.906, blue: 0.882, alpha: 1.0) // #E9E7E1
    })

    public static let hairline = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(white: 1.0, alpha: 0.10)
            : UIColor(white: 0.0, alpha: 0.10)
    })

    public static let inkPrimary = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.949, green: 0.945, blue: 0.925, alpha: 1.0)
            : UIColor(red: 0.075, green: 0.082, blue: 0.098, alpha: 1.0)
    })

    public static let inkSecondary = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.569, green: 0.600, blue: 0.659, alpha: 1.0)
            : UIColor(red: 0.369, green: 0.388, blue: 0.431, alpha: 1.0)
    })

    // MARK: - Signal Accents
    public static let signalOrange = Color(red: 1.0, green: 0.231, blue: 0.114)  // #FF3B1D
    public static let alertCrimson = Color(red: 0.88, green: 0.09, blue: 0.14)
    public static let safeEmerald = Color(red: 0.098, green: 0.722, blue: 0.478) // #19B87A
    public static let cautionAmber = Color(red: 1.0, green: 0.690, blue: 0.125) // #FFB020
    public static let silentCyan = Color(red: 0.12, green: 0.76, blue: 0.88)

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
        .system(size: size, weight: weight, design: .monospaced)
    }

    public static func display(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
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
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(IndustrialTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 1)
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
        HStack(spacing: 8) {
            Text(code)
                .font(IndustrialTheme.mono(10, weight: .bold))
                .foregroundStyle(IndustrialTheme.signalOrange)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(IndustrialTheme.signalOrange.opacity(0.14))
                )
            Text(title)
                .font(IndustrialTheme.mono(11, weight: .semibold))
                .foregroundStyle(IndustrialTheme.inkSecondary)
                .tracking(0.8)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(IndustrialTheme.mono(10, weight: .medium))
                    .foregroundStyle(IndustrialTheme.inkSecondary)
            }
        }
    }
}

public struct StatusLED: View {
    public let color: Color
    public let pulsing: Bool
    public var size: CGFloat = 8

    @State private var pulse = false

    public init(color: Color, pulsing: Bool = true, size: CGFloat = 8) {
        self.color = color
        self.pulsing = pulsing
        self.size = size
    }

    public var body: some View {
        ZStack {
            if pulsing {
                Circle()
                    .fill(color.opacity(0.35))
                    .frame(width: size * 2.1, height: size * 2.1)
                    .scaleEffect(pulse ? 1.25 : 0.75)
                    .opacity(pulse ? 0.15 : 0.65)
            }
            Circle()
                .fill(color)
                .frame(width: size, height: size)
                .shadow(color: color.opacity(0.6), radius: 4)
        }
        .onAppear {
            guard pulsing else { return }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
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
