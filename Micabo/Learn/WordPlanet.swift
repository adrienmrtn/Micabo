import SwiftUI

/// The 150 words of HSK 1 laid out on a sphere the learner can spin.
/// Learned words show their characters, the next lesson's words glow orange,
/// the rest are dots waiting to be lit.
struct WordPlanet: View {
    let learned: Set<String>
    let next: Set<String>
    /// Words won in the lesson just finished: shown as yellow pills that bounce in.
    let fresh: Set<String>
    let freshStart: Date
    @Binding var selected: String?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var yaw = 0.6
    @State private var pitch = -0.25
    @State private var spinFrom = Date()
    @State private var dragging = false
    @State private var lastDrag = CGSize.zero

    private static let words = ContentStore.levelWords
    /// Radians per second while the planet turns on its own.
    private static let speed = 0.22
    private static let dragFactor = 0.012

    /// Evenly spread points on the unit sphere, one per word.
    private static let unit: [(x: Double, y: Double, z: Double)] = {
        let count = words.count
        return (0..<count).map { index in
            let t = (Double(index) + 0.5) / Double(count)
            let phi = acos(1 - 2 * t)
            let theta = Double.pi * (1 + 5.0.squareRoot()) * Double(index)
            return (sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))
        }
    }()

    private struct Spot {
        let index: Int
        let point: CGPoint
        /// 0 at the back of the planet, 1 at the front.
        let depth: Double
    }

    var body: some View {
        GeometryReader { proxy in
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
                Canvas { context, size in
                    draw(in: &context, size: size, date: timeline.date)
                }
            }
            .contentShape(Rectangle())
            .gesture(drag)
            .simultaneousGesture(
                SpatialTapGesture().onEnded { tap in
                    pick(at: tap.location, size: proxy.size)
                }
            )
        }
        .accessibilityElement()
        .accessibilityLabel("Your word planet")
        .accessibilityValue("\(learned.count) of \(Self.words.count) words")
    }

    // MARK: Motion

    private func currentYaw(at date: Date) -> Double {
        guard !dragging, !reduceMotion else { return yaw }
        return yaw + date.timeIntervalSince(spinFrom) * Self.speed
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                if !dragging {
                    yaw = currentYaw(at: Date())
                    dragging = true
                    lastDrag = .zero
                }
                let dx = value.translation.width - lastDrag.width
                let dy = value.translation.height - lastDrag.height
                lastDrag = value.translation
                yaw += Double(dx) * Self.dragFactor
                pitch = max(-1.2, min(1.2, pitch - Double(dy) * Self.dragFactor))
            }
            .onEnded { _ in
                spinFrom = Date()
                dragging = false
            }
    }

    // MARK: Layout

    private func spots(size: CGSize, date: Date) -> [Spot] {
        let radius = max(60, min(170, min(size.width, size.height) / 2 - 26))
        let centre = CGPoint(x: size.width / 2, y: size.height / 2)
        let angle = currentYaw(at: date)
        let cosYaw = cos(angle), sinYaw = sin(angle)
        let cosPitch = cos(pitch), sinPitch = sin(pitch)
        return Self.unit.enumerated().map { index, p in
            let x1 = p.x * cosYaw + p.z * sinYaw
            let z1 = -p.x * sinYaw + p.z * cosYaw
            let y2 = p.y * cosPitch - z1 * sinPitch
            let z2 = p.y * sinPitch + z1 * cosPitch
            return Spot(
                index: index,
                point: CGPoint(x: centre.x + radius * x1, y: centre.y + radius * y2),
                depth: (z2 + 1) / 2
            )
        }
    }

    private func pick(at location: CGPoint, size: CGSize) {
        var best: (word: String, distance: CGFloat)?
        for spot in spots(size: size, date: Date()) where spot.depth > 0.45 {
            let distance = hypot(spot.point.x - location.x, spot.point.y - location.y)
            if distance < 26, distance < (best?.distance ?? .infinity) {
                best = (Self.words[spot.index], distance)
            }
        }
        Haptics.selection()
        withAnimation(.miSnappy) { selected = best?.word }
    }

    // MARK: Drawing

    private func draw(in context: inout GraphicsContext, size: CGSize, date: Date) {
        let all = spots(size: size, date: date).sorted { $0.depth < $1.depth }
        var pills: [Spot] = []

        for spot in all {
            let word = Self.words[spot.index]
            if fresh.contains(word) {
                pills.append(spot)
                continue
            }
            let scale = 0.5 + 0.7 * spot.depth
            var layer = context
            layer.opacity = 0.12 + 0.88 * spot.depth * spot.depth

            let isLearned = learned.contains(word)
            guard isLearned || next.contains(word) else {
                let side = 7 * scale
                let dot = CGRect(x: spot.point.x - side / 2, y: spot.point.y - side / 2, width: side, height: side)
                layer.fill(Path(ellipseIn: dot), with: .color(Color(hex: 0xB8C7D1)))
                continue
            }

            let text = layer.resolve(
                Text(word)
                    .font(.hanzi(19 * scale, .heavy))
                    .foregroundColor(isLearned ? .miBlueDark : Color(hex: 0xB25E00))
            )
            if word == selected {
                let box = text.measure(in: size)
                let halo = CGRect(
                    x: spot.point.x - box.width / 2 - 8,
                    y: spot.point.y - box.height / 2 - 3,
                    width: box.width + 16,
                    height: box.height + 6
                )
                layer.fill(Path(roundedRect: halo, cornerRadius: halo.height / 2), with: .color(.miBlueTint))
            }
            layer.draw(text, at: spot.point)
        }

        let age = max(0, date.timeIntervalSince(freshStart))
        let pop = reduceMotion ? 1 : 1 + 0.9 * exp(-age / 0.7) * abs(cos(age / 0.16))
        for spot in pills {
            let scale = 1.25 * pop
            let text = context.resolve(
                Text(Self.words[spot.index])
                    .font(.hanzi(17 * scale, .heavy))
                    .foregroundColor(Color(hex: 0x3D2A00))
            )
            let box = text.measure(in: size)
            let pill = CGRect(
                x: spot.point.x - box.width / 2 - 9 * scale,
                y: spot.point.y - box.height / 2 - 4 * scale,
                width: box.width + 18 * scale,
                height: box.height + 8 * scale
            )
            let halo = pill.insetBy(dx: -4 * scale, dy: -4 * scale)
            context.fill(Path(roundedRect: halo, cornerRadius: 14 * scale), with: .color(Color(hex: 0xFFD84D).opacity(0.35)))
            context.fill(Path(roundedRect: pill, cornerRadius: 11 * scale), with: .color(Color(hex: 0xFFD84D)))
            context.draw(text, at: spot.point)
        }
    }
}

#Preview {
    WordPlanet(
        learned: ["你", "好", "我", "是", "人", "三", "四", "五"],
        next: ["几", "岁"],
        fresh: ["大"],
        freshStart: Date(),
        selected: .constant(nil)
    )
    .frame(height: 380)
    .background(Color.miFill)
}
