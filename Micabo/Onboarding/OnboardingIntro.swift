import SwiftUI

// MARK: - 1 · Welcome

struct WelcomeStep: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var flow: OnboardingState
    @State private var showSignIn = false

    private struct Tile: Identifiable {
        let id: Int
        let character: String
        let x: CGFloat
        let y: CGFloat
        let background: Color
        let foreground: Color
        let border: Color
        let rotation: Double
        let floatDelay: Double
    }

    private let tiles: [Tile] = [
        Tile(id: 0, character: "你", x: 18, y: 40, background: .miBlue, foreground: .white, border: .miBlue, rotation: -10, floatDelay: 0),
        Tile(id: 1, character: "好", x: 110, y: 6, background: .miYellow, foreground: .miInk, border: .miYellow, rotation: 6, floatDelay: 0.4),
        Tile(id: 2, character: "中", x: 206, y: 46, background: .miGreen, foreground: .white, border: .miGreen, rotation: 12, floatDelay: 0.8),
        Tile(id: 3, character: "文", x: 62, y: 124, background: .white, foreground: .miBlue, border: .miLine, rotation: -4, floatDelay: 1.2),
        Tile(id: 4, character: "学", x: 160, y: 128, background: .miRed, foreground: .white, border: .miRed, rotation: -12, floatDelay: 0.6)
    ]

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 24)

            ZStack(alignment: .topLeading) {
                Color.clear
                ForEach(tiles) { tile in
                    FloatingTile(
                        character: tile.character,
                        background: tile.background,
                        foreground: tile.foreground,
                        border: tile.border,
                        rotation: tile.rotation,
                        popDelay: Double(tile.id) * 0.08,
                        floatDelay: tile.floatDelay
                    )
                    .offset(x: tile.x, y: tile.y)
                }
            }
            .frame(width: 300, height: 220)
            .accessibilityHidden(true)

            HStack(spacing: 12) {
                Mika(mood: .happy, width: 62)
                    .padding(.top, 6)
                Text("micabo")
                    .font(.mi(36, .black))
                    .tracking(-0.7)
                    .foregroundStyle(Color.miInk)
            }
            .padding(.top, 40)
            .appearUp(delay: 0.4)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Micabo")

            Text("Speak and write Chinese, 5 minutes a day")
                .font(.mi(28, .black))
                .foregroundStyle(Color.miInk)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 22)
                .padding(.horizontal, 8)
                .appearUp(delay: 0.5)

            Spacer(minLength: 24)
            Spacer(minLength: 0)

            PrimaryButton(String(localized: "Get started")) { flow.next() }
                .appearUp(delay: 0.65)
            LinkButton(String(localized: "I already have an account")) {
                showSignIn = true
            }
            .sheet(isPresented: $showSignIn) {
                SignInView {
                    // Someone with an account has been through the introduction already.
                    model.hasOnboarded = true
                }
            }
            .padding(.top, 4)
            .appearUp(delay: 0.7)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
        .background(alignment: .trailing) {
            Text("中")
                .font(.hanzi(320, .black))
                .foregroundStyle(Color.miBlueSoft)
                .fixedSize()
                .offset(x: 80, y: 80)
                .accessibilityHidden(true)
        }
        .clipped()
    }
}

private struct FloatingTile: View {
    let character: String
    let background: Color
    let foreground: Color
    let border: Color
    let rotation: Double
    let popDelay: Double
    let floatDelay: Double

    @State private var floating = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(character)
            .font(.hanzi(40))
            .foregroundStyle(foreground)
            .frame(width: 76, height: 76)
            .background(background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(border, lineWidth: 2)
            }
            .rotationEffect(.degrees(rotation))
            .offset(y: floating ? -10 : 0)
            .appearPop(delay: popDelay)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true).delay(floatDelay)) {
                    floating = true
                }
            }
    }
}

// MARK: - 2 · Intro: map of China

struct IntroMapStep: View {
    @EnvironmentObject private var flow: OnboardingState
    @State private var count: Double = 0
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ChinaMapView(shown: shown)
                .padding(.horizontal, 24)
                .padding(.top, 4)

            VStack(alignment: .leading, spacing: 0) {
                CountingText(value: count, suffix: "+")
                    .font(.mi(44, .black))
                    .tracking(-0.8)
                    .foregroundStyle(Color.miYellow)
                    .padding(.top, 6)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                Text("people speak Mandarin")
                    .font(.mi(28, .black))
                    .appearUp(delay: 0.2)
                Text("More native speakers than any other language on Earth.")
                    .font(.mi(16, .semibold))
                    .foregroundStyle(Color(hex: 0xC9D6E8))
                    .lineSpacing(3)
                    .padding(.top, 8)
                    .appearUp(delay: 0.3)
                Text("Source: Ethnologue")
                    .font(.mi(11, .bold))
                    .foregroundStyle(Color(hex: 0x8FA3BF))
                    .padding(.top, 8)
                PageDots(count: 3, index: 0, active: .white, idle: .white.opacity(0.35))
                    .padding(.top, 18)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 28)

            Spacer(minLength: 16)

            PrimaryButton(String(localized: "Next"), kind: .white) { flow.next() }
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
        }
        .onAppear {
            shown = true
            if reduceMotion {
                count = 1_000_000_000
            } else {
                withAnimation(.easeOut(duration: 1.8)) { count = 1_000_000_000 }
            }
        }
    }
}

/// Dotted map: China lights up band by band, with pulsing city pins.
struct ChinaMapView: View {
    let shown: Bool

    var body: some View {
        if let map = DotMapData.china {
            ZStack {
                DotLayer(points: map.base, radius: map.radius, designWidth: map.width, color: Color(hex: 0x2A3A55))
                ForEach(map.bands.indices, id: \.self) { index in
                    DotLayer(points: map.bands[index], radius: map.radius, designWidth: map.width, color: .miBlueMid)
                        .opacity(shown ? 1 : 0)
                        .animation(.easeOut(duration: 0.6).delay(Double(index) * 0.12), value: shown)
                }
                GeometryReader { proxy in
                    let scale = proxy.size.width / map.width
                    ForEach(0..<map.pinCount, id: \.self) { index in
                        MapPin(pulses: true)
                            .position(x: map.pin(index).x * scale, y: map.pin(index).y * scale)
                    }
                }
            }
            .aspectRatio(map.width / map.height, contentMode: .fit)
            .accessibilityHidden(true)
        }
    }
}

struct MapPin: View {
    var pulses = false
    @State private var pulsing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.miYellow, lineWidth: 2)
                .frame(width: 10, height: 10)
                .scaleEffect(pulsing ? 3.2 : 1)
                .opacity(pulses ? (pulsing ? 0 : 1) : 0.35)
            Circle()
                .fill(Color.miYellow)
                .frame(width: 7.2, height: 7.2)
        }
        .onAppear {
            guard pulses, !reduceMotion else { return }
            withAnimation(.easeOut(duration: 1.8).repeatForever(autoreverses: false)) {
                pulsing = true
            }
        }
    }
}

// MARK: - 3 · Intro: a world language

struct IntroWorldStep: View {
    @EnvironmentObject private var flow: OnboardingState

    var body: some View {
        VStack(spacing: 0) {
            WorldMapCard()
                .padding(.horizontal, 24)
                .padding(.top, 8)

            PageDots(count: 3, index: 1)
                .padding(.top, 22)

            Text("A language that opens doors")
                .font(.mi(28, .black))
                .foregroundStyle(Color.miInk)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 20)
                .padding(.horizontal, 28)
            Text("Official in China, Taiwan and Singapore, and one of the 6 official languages of the United Nations.")
                .font(.mi(16, .semibold))
                .foregroundStyle(Color.miInk2)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)
                .padding(.horizontal, 32)
            Text("Source: United Nations")
                .font(.mi(11, .bold))
                .foregroundStyle(Color.miMuted2)
                .padding(.top, 8)

            Spacer(minLength: 16)

            PrimaryButton(String(localized: "Next")) { flow.next() }
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
        }
    }
}

/// World dot map with arcs from New York to Asia.
private struct WorldMapCard: View {
    @State private var drawn = false

    private let designWidth: CGFloat = 342
    private let designHeight: CGFloat = 330

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / designWidth
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Color.miBlueSoft)
                    .frame(width: designWidth, height: designHeight)

                Eyebrow(String(localized: "Spoken and official worldwide"), color: .miMuted)
                    .frame(width: designWidth)
                    .offset(y: 22)

                if let map = DotMapData.world {
                    ZStack(alignment: .topLeading) {
                        DotLayer(points: map.base, radius: map.radius, designWidth: map.width, color: Color(hex: 0x9FB6D6, opacity: 0.55))
                        ForEach(1..<map.pinCount, id: \.self) { index in
                            ArcShape(from: map.pin(index), to: map.pin(0))
                                .trim(from: 0, to: drawn ? 1 : 0)
                                .stroke(Color.miYellow, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                                .animation(.easeOut(duration: 1.2).delay(0.2 + Double(index) * 0.15), value: drawn)
                        }
                        ForEach(0..<map.pinCount, id: \.self) { index in
                            MapPin()
                                .position(map.pin(index))
                        }
                    }
                    .frame(width: map.width, height: map.height)
                    .offset(x: 16, y: 80)
                }

                MapChip(String(localized: "UN · New York")).offset(x: 108, y: 45)
                MapChip(String(localized: "Beijing")).offset(x: 277, y: 46)
                MapChip(String(localized: "Singapore")).offset(x: 266, y: 95)
            }
            .frame(width: designWidth, height: designHeight, alignment: .topLeading)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .scaleEffect(scale, anchor: .topLeading)
        }
        .aspectRatio(designWidth / designHeight, contentMode: .fit)
        .onAppear { drawn = true }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Map: Mandarin is spoken and official from New York to Beijing and Singapore")
    }
}

private struct MapChip: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .black, design: .rounded))
            .foregroundStyle(Color.miInk)
            .fixedSize()
            .padding(.horizontal, 8)
            .frame(height: 22)
            .background(.white, in: Capsule())
            .shadow(color: Color.miInk.opacity(0.15), radius: 1.5, y: 1)
    }
}

private struct ArcShape: Shape {
    let from: CGPoint
    let to: CGPoint

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: from)
        path.addQuadCurve(to: to, control: CGPoint(x: (from.x + to.x) / 2, y: -12.7))
        return path
    }
}

// MARK: - 4 · Intro: your turn

struct IntroTurnStep: View {
    @EnvironmentObject private var flow: OnboardingState

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                ChatBubble(initial: "S", avatar: .miYellow, hanzi: "你好！", gloss: String(localized: "nǐ hǎo! · hello"), mine: false)
                    .appearUp(delay: 0.15)
                ChatBubble(initial: "K", avatar: .miGreen, hanzi: "你学中文吗？", gloss: String(localized: "nǐ xué zhōngwén ma? · are you learning Chinese?"), mine: false)
                    .appearUp(delay: 0.65)
                ChatBubble(initial: "A", avatar: .miYellow, hanzi: "我也学！", gloss: String(localized: "wǒ yě xué! · me too!"), mine: true)
                    .appearUp(delay: 1.15)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 22)
            .frame(maxWidth: .infinity, minHeight: 300)
            .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .padding(.horizontal, 24)
            .padding(.top, 8)

            PageDots(count: 3, index: 2)
                .padding(.top, 22)

            Text("Millions are learning it. Now it’s your turn.")
                .font(.mi(28, .black))
                .foregroundStyle(Color.miInk)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 20)
                .padding(.horizontal, 28)
            Text("Around 200 million people already speak Mandarin as a second language.")
                .font(.mi(16, .semibold))
                .foregroundStyle(Color.miInk2)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)
                .padding(.horizontal, 32)
            Text("Source: Ethnologue")
                .font(.mi(11, .bold))
                .foregroundStyle(Color.miMuted2)
                .padding(.top, 8)

            Spacer(minLength: 16)

            PrimaryButton(String(localized: "Let’s start")) { flow.next() }
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
        }
    }
}

private struct ChatBubble: View {
    let initial: String
    let avatar: Color
    let hanzi: String
    let gloss: String
    let mine: Bool

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if mine { Spacer(minLength: 24) }
            if !mine { avatarView }
            VStack(alignment: .leading, spacing: 1) {
                Text(hanzi).font(.hanzi(17))
                Text(gloss).font(.mi(11, .bold)).opacity(0.75)
            }
            .foregroundStyle(mine ? Color.white : Color.miInk)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                mine ? Color.miBlue : Color.white,
                in: UnevenRoundedRectangle(
                    topLeadingRadius: 18,
                    bottomLeadingRadius: mine ? 18 : 6,
                    bottomTrailingRadius: mine ? 6 : 18,
                    topTrailingRadius: 18,
                    style: .continuous
                )
            )
            if mine { avatarView }
            if !mine { Spacer(minLength: 24) }
        }
        .accessibilityElement(children: .combine)
    }

    private var avatarView: some View {
        Text(initial)
            .font(.mi(13, .black))
            .foregroundStyle(Color.miInk)
            .frame(width: 32, height: 32)
            .background(avatar, in: Circle())
    }
}
