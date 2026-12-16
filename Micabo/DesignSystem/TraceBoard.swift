import SwiftUI

/// Builds a path in design coordinates and scales it to the view. Works with `trim` for draw-on effects.
struct DesignShape: Shape {
    let designSize: CGSize
    let build: @Sendable (inout Path) -> Void

    func path(in rect: CGRect) -> Path {
        var path = Path()
        build(&path)
        return path.applying(CGAffineTransform(
            scaleX: rect.width / designSize.width,
            y: rect.height / designSize.height
        ))
    }
}

/// The square practice grid (田字格 with diagonals).
struct TianGrid: View {
    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            ZStack {
                Rectangle()
                    .stroke(Color(hex: 0xEBB7AF), lineWidth: 2)
                Path { path in
                    path.move(to: CGPoint(x: side / 2, y: 0))
                    path.addLine(to: CGPoint(x: side / 2, y: side))
                    path.move(to: CGPoint(x: 0, y: side / 2))
                    path.addLine(to: CGPoint(x: side, y: side / 2))
                }
                .stroke(Color(hex: 0xEBB7AF), style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))
                Path { path in
                    path.move(to: .zero)
                    path.addLine(to: CGPoint(x: side, y: side))
                    path.move(to: CGPoint(x: side, y: 0))
                    path.addLine(to: CGPoint(x: 0, y: side))
                }
                .stroke(Color(hex: 0xF4D6D1), style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// Plays the strokes of a character one after the other, in writing order.
struct StrokeDemo: View, Animatable {
    let data: CharacterStrokes
    let side: CGFloat
    /// 0 = nothing drawn, `data.count` = every stroke drawn.
    var progress: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        ZStack {
            ForEach(0..<data.count, id: \.self) { index in
                let amount = min(max(progress - CGFloat(index), 0), 1)
                if amount > 0 {
                    data.median(index, side: side)
                        .trim(from: 0, to: amount)
                        .stroke(Color.miBlue, style: StrokeStyle(lineWidth: side * 0.18, lineCap: .round, lineJoin: .round))
                        .mask { data.outline(index, side: side) }
                }
            }
        }
        .frame(width: side, height: side)
    }
}

/// Finger-tracing surface: grid, ghost character, a "show me" demo and the user's ink.
/// When stroke data exists for the character, the demo follows the real stroke order;
/// otherwise it falls back to a simple reveal.
///
/// With stroke data, each stroke the learner draws is checked against the expected one:
/// it must start and end near the right places, in the right order. An accepted stroke
/// snaps to its proper shape; a wrong one is rejected and the expected stroke flashes.
struct TraceBoard: View {
    let character: String
    var showGuide = true
    @Binding var strokes: [[CGPoint]]
    /// Increment to play the demo.
    var demoTrigger = 0
    /// Called each time a drawn stroke is rejected.
    var onMiss: () -> Void = {}

    @State private var current: [CGPoint] = []
    @State private var reveal: CGFloat = 0
    @State private var demoProgress: CGFloat = 0
    @State private var demoOpacity: Double = 0
    @State private var hintOpacity: Double = 0

    private var data: CharacterStrokes? {
        StrokeStore.shared.strokes(for: character)
    }

    var body: some View {
        GeometryReader { proxy in
            let side = proxy.size.width
            let inner = side * 0.86
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.miPaper)
                TianGrid()
                    .padding(side * 0.05)
                if let data {
                    if showGuide {
                        data.fullOutline(side: inner)
                            .fill(Color(hex: 0xE4E8EC))
                            .frame(width: inner, height: inner)
                            .transition(.opacity)
                    }
                    // Accepted strokes, in their proper shape.
                    ForEach(0..<min(strokes.count, data.count), id: \.self) { index in
                        data.outline(index, side: inner)
                            .fill(Color.miInk)
                            .frame(width: inner, height: inner)
                            .transition(.opacity)
                    }
                    // The stroke to draw next, flashed after a miss.
                    if strokes.count < data.count {
                        data.outline(strokes.count, side: inner)
                            .fill(Color.miOrange)
                            .frame(width: inner, height: inner)
                            .opacity(hintOpacity)
                    }
                    StrokeDemo(data: data, side: inner, progress: demoProgress)
                        .opacity(demoOpacity)
                } else {
                    if showGuide {
                        Text(character)
                            .font(.hanzi(side * 0.75))
                            .foregroundStyle(Color(hex: 0xE4E8EC))
                            .transition(.opacity)
                    }
                    Text(character)
                        .font(.hanzi(side * 0.75))
                        .foregroundStyle(Color.miBlue)
                        .frame(width: side, height: side)
                        .mask(alignment: .leading) {
                            Rectangle().frame(width: side * reveal)
                        }
                }
                Canvas { context, _ in
                    let style = StrokeStyle(lineWidth: side * 0.045, lineCap: .round, lineJoin: .round)
                    let drawn = data == nil ? strokes + [current] : [current]
                    for stroke in drawn where !stroke.isEmpty {
                        var path = Path()
                        path.move(to: stroke[0])
                        if stroke.count == 1 {
                            path.addLine(to: stroke[0])
                        } else {
                            for point in stroke.dropFirst() { path.addLine(to: point) }
                        }
                        context.stroke(path, with: .color(.miInk), style: style)
                    }
                }
            }
            .frame(width: side, height: side)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if current.isEmpty { Haptics.impact(.soft, intensity: 0.7) }
                        current.append(value.location)
                    }
                    .onEnded { _ in
                        finishStroke(side: side, inner: inner)
                    }
            )
        }
        .aspectRatio(1, contentMode: .fit)
        .animation(.easeInOut(duration: 0.2), value: showGuide)
        .onChange(of: demoTrigger) { _, _ in playDemo() }
        .accessibilityElement()
        .accessibilityLabel("Tracing area for \(character)")
        .accessibilityAddTraits(.allowsDirectInteraction)
    }

    private func finishStroke(side: CGFloat, inner: CGFloat) {
        let drawn = current
        current = []
        guard let data else {
            strokes.append(drawn)
            Haptics.impact(.light)
            return
        }
        guard strokes.count < data.count else { return }
        let offset = (side - inner) / 2
        let unit = drawn.map { CGPoint(x: ($0.x - offset) / inner, y: ($0.y - offset) / inner) }
        if Self.matches(unit, expected: data.medianPoints(strokes.count)) {
            withAnimation(.easeOut(duration: 0.15)) { strokes.append(drawn) }
            if strokes.count == data.count {
                Haptics.success()
            } else {
                Haptics.impact(.light)
            }
        } else {
            Haptics.error()
            onMiss()
            hintOpacity = 0.85
            withAnimation(.easeOut(duration: 0.9).delay(0.25)) { hintOpacity = 0 }
        }
    }

    private static func length(_ points: [CGPoint]) -> CGFloat {
        guard points.count > 1 else { return 0 }
        var total: CGFloat = 0
        for index in 1..<points.count {
            total += hypot(points[index].x - points[index - 1].x, points[index].y - points[index - 1].y)
        }
        return total
    }

    /// Whether a drawn stroke (unit square) follows the expected centre line closely enough.
    /// Deliberately lenient: a finger is not a brush.
    private static func matches(_ drawn: [CGPoint], expected: [CGPoint]) -> Bool {
        guard let start = drawn.first, let end = drawn.last,
              let wantedStart = expected.first, let wantedEnd = expected.last else { return false }
        let wantedLength = length(expected)
        let tolerance = max(0.22, min(0.32, wantedLength * 0.6))
        let startOff = hypot(start.x - wantedStart.x, start.y - wantedStart.y)
        let endOff = hypot(end.x - wantedEnd.x, end.y - wantedEnd.y)
        guard startOff < tolerance, endOff < tolerance else { return false }
        // Long strokes must really be drawn, not tapped.
        if wantedLength > 0.2, length(drawn) < wantedLength * 0.45 { return false }
        // A stroke drawn backwards starts near the end and ends near the start.
        let reversedStart = hypot(start.x - wantedEnd.x, start.y - wantedEnd.y)
        if wantedLength > 0.2, reversedStart < startOff { return false }
        return true
    }

    private func playDemo() {
        guard let data else {
            reveal = 0
            withAnimation(.easeInOut(duration: 1.4)) { reveal = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                withAnimation(.easeOut(duration: 0.4)) { reveal = 0 }
            }
            return
        }
        let total = CGFloat(data.count)
        let duration = 0.45 * Double(data.count)
        demoProgress = 0
        demoOpacity = 1
        withAnimation(.linear(duration: duration)) { demoProgress = total }
        DispatchQueue.main.asyncAfter(deadline: .now() + duration + 1.0) {
            withAnimation(.easeOut(duration: 0.4)) { demoOpacity = 0 }
        }
    }
}
