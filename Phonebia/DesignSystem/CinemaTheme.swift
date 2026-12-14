import SwiftUI

public enum CinemaTheme {
    // MARK: - Darkroom Palette (35mm Reel of Life)
    public static let cinemaObsidian = Color(red: 0.039, green: 0.035, blue: 0.031)       // #0A0908
    public static let celluloidSurface = Color(red: 0.078, green: 0.075, blue: 0.067)     // #141311
    public static let elevatedReel = Color(red: 0.118, green: 0.110, blue: 0.098)         // #1E1C19

    public static let ivoryInk = Color(red: 0.957, green: 0.929, blue: 0.878)             // #F4EDE0
    public static let silverHalideSecondary = Color(red: 0.620, green: 0.588, blue: 0.537)// #9E9689

    public static let kodakGold = Color(red: 0.898, green: 0.663, blue: 0.235)            // #E5A93C
    public static let tealAccent = Color(red: 0.059, green: 0.463, blue: 0.431)           // #0F766E
    public static let orangeAccent = Color(red: 0.851, green: 0.467, blue: 0.024)         // #D97706
    public static let safelightRed = Color(red: 0.863, green: 0.149, blue: 0.149)         // #DC2626
    public static let hazardAmber = Color(red: 0.980, green: 0.800, blue: 0.082)          // #FACC15

    public static let hairline = kodakGold.opacity(0.18)

    public static func color(fromHex hex: String) -> Color {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (229, 169, 60)
        }
        return Color(red: Double(r) / 255.0, green: Double(g) / 255.0, blue: Double(b) / 255.0)
    }

    // MARK: - Typography
    public static func serif(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    public static func rounded(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    public static func mono(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

// MARK: - Cinema UI Components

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
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(backgroundColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 1)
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
        HStack(spacing: 8) {
            Text(code)
                .font(CinemaTheme.mono(10, weight: .bold))
                .foregroundStyle(CinemaTheme.cinemaObsidian)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(CinemaTheme.kodakGold)
                )
            Text(title)
                .font(CinemaTheme.mono(11, weight: .semibold))
                .foregroundStyle(CinemaTheme.ivoryInk.opacity(0.88))
                .tracking(0.6)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(CinemaTheme.mono(10, weight: .medium))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
            }
        }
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
            .font(CinemaTheme.rounded(15, weight: .bold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(fill.opacity(configuration.isPressed ? 0.85 : 1.0))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(CinemaTheme.ivoryInk.opacity(0.14), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.75), value: configuration.isPressed)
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
            let holeWidth: CGFloat = 10
            let holeHeight: CGFloat = 6
            let spacing: CGFloat = 18
            let y = (size.height - holeHeight) / 2
            var x: CGFloat = 6
            while x + holeWidth <= size.width - 4 {
                let rect = CGRect(x: x, y: y, width: holeWidth, height: holeHeight)
                let rounded = Path(roundedRect: rect, cornerRadius: 1.5)
                context.fill(rounded, with: .color(holeColor))
                context.stroke(rounded, with: .color(CinemaTheme.kodakGold.opacity(0.22)), lineWidth: 0.5)
                x += spacing
            }
        }
        .frame(height: 12)
        .clipShape(RoundedRectangle(cornerRadius: 2))
    }
}

public struct ViewfinderCornerBrackets: View {
    public var color: Color = CinemaTheme.kodakGold.opacity(0.75)
    public var length: CGFloat = 18
    public var lineWidth: CGFloat = 1.6

    public init(
        color: Color = CinemaTheme.kodakGold.opacity(0.75),
        length: CGFloat = 18,
        lineWidth: CGFloat = 1.6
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
                // Top-left
                path.move(to: CGPoint(x: 0, y: l))
                path.addLine(to: .zero)
                path.addLine(to: CGPoint(x: l, y: 0))

                // Top-right
                path.move(to: CGPoint(x: w - l, y: 0))
                path.addLine(to: CGPoint(x: w, y: 0))
                path.addLine(to: CGPoint(x: w, y: l))

                // Bottom-left
                path.move(to: CGPoint(x: 0, y: h - l))
                path.addLine(to: CGPoint(x: 0, y: h))
                path.addLine(to: CGPoint(x: l, y: h))

                // Bottom-right
                path.move(to: CGPoint(x: w - l, y: h))
                path.addLine(to: CGPoint(x: w, y: h))
                path.addLine(to: CGPoint(x: w, y: h - l))
            }
            .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
        }
        .allowsHitTesting(false)
    }
}
