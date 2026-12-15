import SwiftUI

// MARK: - Buttons

/// Springy press with a light haptic. The base style for every tappable surface.
struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.96
    var haptic = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .animation(.miSnappy, value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed && haptic { Haptics.tap() }
            }
    }
}

/// The 56pt pill used for every main action.
struct PrimaryButton: View {
    enum Kind { case blue, white, whiteBlue, green, red, muted, dark, soft, outline }

    let title: String
    var kind: Kind = .blue
    var icon: String? = nil
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    init(_ title: String, kind: Kind = .blue, icon: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.kind = kind
        self.icon = icon
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon {
                    Image(systemName: icon).font(.system(size: 18, weight: .bold))
                }
                Text(title).font(.mi(17, .black))
            }
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(background, in: Capsule())
            .overlay {
                if kind == .outline {
                    Capsule().strokeBorder(Color.miLine, lineWidth: 2)
                }
            }
            .opacity(isEnabled ? 1 : 0.4)
            .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
        .animation(.easeOut(duration: 0.2), value: isEnabled)
    }

    private var background: Color {
        switch kind {
        case .blue: return .miBlue
        case .white, .whiteBlue, .outline: return .white
        case .green: return .miGreenDark
        case .red: return .miRedDark
        case .muted: return .miTrack
        case .dark: return Color(hex: 0x15171C)
        case .soft: return .miBlueSoft
        }
    }

    private var foreground: Color {
        switch kind {
        case .blue, .green, .red, .dark: return .white
        case .white: return .miNavy
        case .whiteBlue, .soft: return .miBlue
        case .muted: return .miInk2
        case .outline: return .miInk
        }
    }
}

/// Secondary text action under a primary button.
struct LinkButton: View {
    let title: String
    var color: Color = .miBlue
    let action: () -> Void

    init(_ title: String, color: Color = .miBlue, action: @escaping () -> Void) {
        self.title = title
        self.color = color
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.mi(14, .heavy))
                .foregroundStyle(color)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }
}

/// Round icon button (close, back, speaker…) with a 44pt hit area.
struct IconButton: View {
    let systemName: String
    var size: CGFloat = 44
    var iconSize: CGFloat = 18
    var foreground: Color = .miMuted
    var background: Color = .clear
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: iconSize, weight: .bold))
                .foregroundStyle(foreground)
                .frame(width: size, height: size)
                .background(background, in: Circle())
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.9))
        .accessibilityLabel(label)
    }
}

// MARK: - Progress

struct ProgressBar: View {
    var value: Double
    var height: CGFloat = 10
    var tint: Color = .miGreen
    var track: Color = .miTrack

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(tint)
                    .frame(width: max(height, proxy.size.width * min(max(value, 0), 1)))
                    .opacity(value > 0 ? 1 : 0)
            }
        }
        .frame(height: height)
        .animation(.miSmooth, value: value)
        .accessibilityElement()
        .accessibilityLabel("Progress")
        .accessibilityValue("\(Int(value * 100)) percent")
    }
}

/// Three-dot page indicator with a wide active dot.
struct PageDots: View {
    let count: Int
    let index: Int
    var active: Color = .miBlue
    var idle: Color = .miDot

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i == index ? active : idle)
                    .frame(width: i == index ? 22 : 8, height: 8)
            }
        }
        .animation(.miSnappy, value: index)
        .accessibilityHidden(true)
    }
}

// MARK: - Options

/// A selectable row: icon tile, title, optional subtitle, optional badge.
struct OptionRow: View {
    enum Icon {
        case symbol(String)
        case text(String)
        case level(Int)
    }

    enum Indicator { case radio, checkbox }

    let icon: Icon
    let title: String
    var subtitle: String? = nil
    var badge: String? = nil
    let selected: Bool
    var indicator: Indicator = .radio
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.selection()
            action()
        } label: {
            HStack(spacing: 12) {
                iconTile
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.mi(16, .heavy))
                        .foregroundStyle(Color.miInk)
                    if let subtitle {
                        Text(subtitle)
                            .font(.mi(13, .bold))
                            .foregroundStyle(Color.miMuted)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let badge {
                    Text(badge)
                        .font(.mi(11, .black))
                        .foregroundStyle(Color.miGreenDeep)
                        .padding(.horizontal, 8)
                        .frame(height: 22)
                        .background(Color.miGreenSoft, in: Capsule())
                }
                indicatorView
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(selected ? Color.miBlueSoft : .white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(selected ? Color.miBlue : Color.miLine, lineWidth: selected ? 3 : 2)
            }
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.98, haptic: false))
        .animation(.miSnappy, value: selected)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var iconTile: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(selected ? Color.white : Color.miBlueSoft)
            switch icon {
            case .symbol(let name):
                Image(systemName: name)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.miBlue)
            case .text(let text):
                Text(text)
                    .font(.mi(18, .black))
                    .foregroundStyle(Color.miBlue)
            case .level(let level):
                LevelBars(level: level)
            }
        }
        .frame(width: 40, height: 40)
    }

    @ViewBuilder
    private var indicatorView: some View {
        switch indicator {
        case .radio:
            if selected {
                CheckMark(size: 24, color: .miBlue)
                    .transition(.scale.combined(with: .opacity))
            }
        case .checkbox:
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(selected ? Color.miBlue : .clear)
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(selected ? Color.miBlue : Color.miLineStrong, lineWidth: 2)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .black))
                        .foregroundStyle(.white)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(width: 24, height: 24)
        }
    }
}

/// Four rising bars, filled up to `level`.
struct LevelBars: View {
    let level: Int

    var body: some View {
        HStack(alignment: .bottom, spacing: 1.5) {
            ForEach(0..<4, id: \.self) { i in
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(i < level ? Color.miBlue : Color.miDot)
                    .frame(width: 4, height: 4 + CGFloat(i) * 4.5)
            }
        }
        .frame(height: 18, alignment: .bottom)
    }
}

/// White check on a filled circle.
struct CheckMark: View {
    var size: CGFloat = 24
    var color: Color = .miGreen

    var body: some View {
        Image(systemName: "checkmark")
            .font(.system(size: size * 0.5, weight: .black))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color, in: Circle())
    }
}

// MARK: - Text blocks

/// Small uppercase label above a title.
struct Eyebrow: View {
    let text: String
    var color: Color = .miBlue

    init(_ text: String, color: Color = .miBlue) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text)
            .font(.mi(12, .heavy))
            .tracking(0.7)
            .textCase(.uppercase)
            .foregroundStyle(color)
    }
}

/// Blue note with a star, used to react to an answer.
struct Callout: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "star.fill")
                .font(.system(size: 16))
                .foregroundStyle(Color.miBlue)
                .padding(.top, 1)
            Text(text)
                .font(.mi(14, .bold))
                .foregroundStyle(Color.miBlueDeep)
                .lineSpacing(2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// Character on a rounded tile.
struct HanziTile: View {
    let character: String
    var size: CGFloat = 52
    var background: Color = .miBlue
    var foreground: Color = .white
    var border: Color? = nil

    var body: some View {
        Text(character)
            .font(.hanzi(size * 0.5))
            .foregroundStyle(foreground)
            .frame(width: size, height: size)
            .background(background, in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
            .overlay {
                if let border {
                    RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                        .strokeBorder(border, lineWidth: 2)
                }
            }
    }
}

/// Flame and day count.
struct StreakBadge: View {
    let count: Int

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "flame.fill").foregroundStyle(Color.miOrange)
            Text("\(count)")
                .font(.mi(15, .heavy))
                .foregroundStyle(Color.miInk)
                .contentTransition(.numericText())
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) day streak")
    }
}

/// Round speaker button that reads a word aloud.
struct SpeakButton: View {
    let text: String
    var size: CGFloat = 36
    var background: Color = .miBlueSoft
    var foreground: Color = .miBlue
    @State private var bounce = 0

    var body: some View {
        Button {
            bounce += 1
            Speaker.shared.say(text)
        } label: {
            Image(systemName: "speaker.wave.2.fill")
                .font(.system(size: size * 0.42, weight: .bold))
                .foregroundStyle(foreground)
                .symbolEffect(.bounce, value: bounce)
                .frame(width: size, height: size)
                .background(background, in: Circle())
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.9))
        .accessibilityLabel("Play \(text)")
    }
}

extension View {
    /// White card with a hairline border.
    func cardBorder(radius: CGFloat = 20, color: Color = .miLine, lineWidth: CGFloat = 1) -> some View {
        overlay {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(color, lineWidth: lineWidth)
        }
    }
}

// MARK: - Layout

/// Wrapping row layout for word tiles.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    var centered = false

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        let rows = makeRows(maxWidth: maxWidth, subviews: subviews)
        let height = rows.reduce(CGFloat(0)) { $0 + $1.height } + spacing * CGFloat(max(rows.count - 1, 0))
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: maxWidth.isFinite ? maxWidth : width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = makeRows(maxWidth: bounds.width, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX + (centered ? (bounds.width - row.width) / 2 : 0)
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(
                    at: CGPoint(x: x, y: y + (row.height - size.height) / 2),
                    proposal: ProposedViewSize(size)
                )
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func makeRows(maxWidth: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var current = Row()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            if needed > maxWidth, !current.indices.isEmpty {
                rows.append(current)
                current = Row()
            }
            current.width = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            current.height = max(current.height, size.height)
            current.indices.append(index)
        }
        if !current.indices.isEmpty { rows.append(current) }
        return rows
    }
}

// MARK: - Celebration

/// Looping confetti drawn in one Canvas. Static when Reduce Motion is on.
struct ConfettiView: View {
    private struct Piece {
        let x: Double
        let phase: Double
        let speed: Double
        let spin: Double
        let color: Color
    }

    private let pieces: [Piece]
    @State private var start = Date()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(count: Int = 36, colors: [Color] = [.miYellow, .miGreen, .miRed, .miBlue]) {
        pieces = (0..<count).map { index in
            Piece(
                x: Double.random(in: 0...1),
                phase: Double.random(in: 0...1),
                speed: Double.random(in: 0.22...0.42),
                spin: Double.random(in: 0.6...1.6) * (index.isMultiple(of: 2) ? 1 : -1),
                color: colors[index % colors.count]
            )
        }
    }

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            Canvas { context, size in
                let elapsed = reduceMotion ? 1.3 : timeline.date.timeIntervalSince(start)
                for piece in pieces {
                    let progress = (elapsed * piece.speed + piece.phase).truncatingRemainder(dividingBy: 1)
                    var layer = context
                    layer.translateBy(x: piece.x * size.width, y: -20 + progress * (size.height + 40))
                    layer.rotate(by: .degrees(progress * 540 * piece.spin))
                    layer.fill(
                        Path(roundedRect: CGRect(x: -5, y: -5, width: 10, height: 10), cornerRadius: 2),
                        with: .color(piece.color)
                    )
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Illustrations

/// The noodle bowl used on the chapter card and in lessons.
struct BowlIllustration: View {
    var body: some View {
        Canvas { context, size in
            var ctx = context
            let scale = min(size.width / 92, size.height / 78)
            ctx.scaleBy(x: scale, y: scale)

            ctx.fill(Path(ellipseIn: CGRect(x: 16, y: 65, width: 60, height: 10)), with: .color(.miDot))

            var bowl = Path()
            bowl.addArc(center: .zero, radius: 1, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
            bowl.closeSubpath()
            let placed = bowl.applying(CGAffineTransform(translationX: 46, y: 34).scaledBy(x: 36, y: 34))
            ctx.fill(placed, with: .color(.miBlue))

            var rim = Path()
            rim.move(to: CGPoint(x: 10, y: 34))
            rim.addLine(to: CGPoint(x: 82, y: 34))
            ctx.stroke(rim, with: .color(.miBlueDark), lineWidth: 3)

            var shine = Path()
            shine.move(to: CGPoint(x: 22, y: 44))
            shine.addCurve(to: CGPoint(x: 70, y: 44), control1: CGPoint(x: 36, y: 50), control2: CGPoint(x: 56, y: 50))
            ctx.stroke(shine, with: .color(.white.opacity(0.5)), style: StrokeStyle(lineWidth: 3, lineCap: .round))

            var noodles = Path()
            for (x, lift) in [(24.0, 8.0), (36.0, 9.0), (48.0, 8.0), (60.0, 7.0)] {
                noodles.move(to: CGPoint(x: x, y: 34))
                noodles.addCurve(
                    to: CGPoint(x: x + 8, y: 34),
                    control1: CGPoint(x: x + 2, y: 34 - lift),
                    control2: CGPoint(x: x + 6, y: 34 - lift)
                )
            }
            ctx.stroke(noodles, with: .color(.miYellow), style: StrokeStyle(lineWidth: 3, lineCap: .round))

            var sticks = Path()
            sticks.move(to: CGPoint(x: 54, y: 30))
            sticks.addLine(to: CGPoint(x: 80, y: 4))
            sticks.move(to: CGPoint(x: 60, y: 31))
            sticks.addLine(to: CGPoint(x: 86, y: 8))
            ctx.stroke(sticks, with: .color(Color(hex: 0x8B5A2B)), style: StrokeStyle(lineWidth: 3, lineCap: .round))

            ctx.fill(Path(ellipseIn: CGRect(x: 28, y: 18, width: 4, height: 4)), with: .color(.miLineStrong))
            ctx.fill(Path(ellipseIn: CGRect(x: 38, y: 10, width: 4, height: 4)), with: .color(.miLineStrong))
        }
        .aspectRatio(92 / 78, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

// MARK: - Dotted maps

struct DotMapData: Decodable {
    let width: Double
    let height: Double
    let radius: Double
    let base: [Double]
    let bands: [[Double]]
    let pins: [Double]

    static let china = load("map_china")
    static let world = load("map_world")

    private static func load(_ name: String) -> DotMapData? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(DotMapData.self, from: data)
    }

    func pin(_ index: Int) -> CGPoint {
        CGPoint(x: pins[index * 2], y: pins[index * 2 + 1])
    }

    var pinCount: Int { pins.count / 2 }
}

/// One layer of map dots, given as a flat [x, y, x, y…] list in design points.
struct DotLayer: View {
    let points: [Double]
    let radius: Double
    let designWidth: Double
    let color: Color

    var body: some View {
        Canvas { context, size in
            let scale = size.width / designWidth
            let r = radius * scale
            var path = Path()
            var index = 0
            while index + 1 < points.count {
                path.addEllipse(in: CGRect(
                    x: points[index] * scale - r,
                    y: points[index + 1] * scale - r,
                    width: r * 2,
                    height: r * 2
                ))
                index += 2
            }
            context.fill(path, with: .color(color))
        }
    }
}

/// Counts up to a number while animating.
struct CountingText: View, Animatable {
    var value: Double
    var suffix: String = ""

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(Int(value.rounded()).formatted(.number.grouping(.automatic)) + suffix)
            .monospacedDigit()
    }
}
