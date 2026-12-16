import SwiftUI

// MARK: - 13 · With / without Micabo

struct MemoryStep: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var flow: OnboardingState

    var body: some View {
        OnboardingPage(
            title: String(localized: "Why most people forget, and how you won’t"),
            subtitle: String(localized: "With \(model.dailyMinutes) minutes a day, \(model.displayName)")
        ) {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    ForgettingCurveChart()
                    VStack(alignment: .leading, spacing: 8) {
                        legendRow(color: .miBlue, title: String(localized: "With Micabo"), detail: String(localized: "reviews at the right time"))
                        legendRow(color: Color(hex: 0xA3AFB8), title: String(localized: "On your own"), detail: String(localized: "learn, forget, repeat"))
                    }
                }
                .padding(16)
                .cardBorder(radius: 22)

                Text("Illustration based on the forgetting curve: reviewing at the right moment helps memories last.")
                    .font(.mi(12, .semibold))
                    .foregroundStyle(Color.miMuted2)
                    .lineSpacing(2)
            }
        } footer: {
            PrimaryButton(String(localized: "Continue")) { flow.next() }
        }
    }

    private func legendRow(color: Color, title: String, detail: String) -> some View {
        HStack(spacing: 8) {
            Capsule().fill(color).frame(width: 22, height: 5)
            Text(title).font(.mi(14, .heavy)).foregroundStyle(Color.miInk)
            Text(detail).font(.mi(13, .semibold)).foregroundStyle(Color.miMuted)
        }
    }
}

/// Two curves drawn on: memory with spaced reviews versus without.
private struct ForgettingCurveChart: View {
    @State private var drawn = false
    private let design = CGSize(width: 322, height: 210)

    var body: some View {
        GeometryReader { proxy in
            let sx = proxy.size.width / design.width
            let sy = proxy.size.height / design.height
            ZStack(alignment: .topLeading) {
                DesignShape(designSize: design) { path in
                    path.move(to: CGPoint(x: 30, y: 30))
                    path.addLine(to: CGPoint(x: 30, y: 185))
                    path.addLine(to: CGPoint(x: 312, y: 185))
                }
                .stroke(Color.miDot, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))

                DesignShape(designSize: design) { path in
                    path.move(to: CGPoint(x: 30, y: 40))
                    path.addCurve(to: CGPoint(x: 90, y: 150), control1: CGPoint(x: 50, y: 110), control2: CGPoint(x: 60, y: 138))
                    path.addLine(to: CGPoint(x: 90, y: 82))
                    path.addCurve(to: CGPoint(x: 160, y: 162), control1: CGPoint(x: 110, y: 135), control2: CGPoint(x: 130, y: 152))
                    path.addLine(to: CGPoint(x: 160, y: 104))
                    path.addCurve(to: CGPoint(x: 230, y: 172), control1: CGPoint(x: 180, y: 150), control2: CGPoint(x: 200, y: 166))
                    path.addLine(to: CGPoint(x: 230, y: 124))
                    path.addCurve(to: CGPoint(x: 306, y: 182), control1: CGPoint(x: 250, y: 164), control2: CGPoint(x: 270, y: 176))
                }
                .trim(from: 0, to: drawn ? 1 : 0)
                .stroke(Color(hex: 0xA3AFB8), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                .animation(.easeInOut(duration: 1.4).delay(0.2), value: drawn)

                DesignShape(designSize: design) { path in
                    path.move(to: CGPoint(x: 30, y: 40))
                    path.addCurve(to: CGPoint(x: 65, y: 64), control1: CGPoint(x: 42, y: 60), control2: CGPoint(x: 52, y: 66))
                    path.addLine(to: CGPoint(x: 65, y: 50))
                    path.addCurve(to: CGPoint(x: 115, y: 62), control1: CGPoint(x: 82, y: 64), control2: CGPoint(x: 98, y: 66))
                    path.addLine(to: CGPoint(x: 115, y: 44))
                    path.addCurve(to: CGPoint(x: 180, y: 54), control1: CGPoint(x: 138, y: 56), control2: CGPoint(x: 158, y: 58))
                    path.addLine(to: CGPoint(x: 180, y: 38))
                    path.addCurve(to: CGPoint(x: 306, y: 34), control1: CGPoint(x: 210, y: 46), control2: CGPoint(x: 250, y: 46))
                }
                .trim(from: 0, to: drawn ? 1 : 0)
                .stroke(Color.miBlue, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                .animation(.easeInOut(duration: 1.6).delay(0.9), value: drawn)

                ForEach(Array([CGPoint(x: 65, y: 50), CGPoint(x: 115, y: 44), CGPoint(x: 180, y: 38)].enumerated()), id: \.offset) { index, point in
                    Circle()
                        .fill(Color.miBlue)
                        .overlay { Circle().stroke(.white, lineWidth: 2.5) }
                        .frame(width: 11, height: 11)
                        .scaleEffect(drawn ? 1 : 0)
                        .animation(.miBouncy.delay(1.3 + Double(index) * 0.3), value: drawn)
                        .position(x: point.x * sx, y: point.y * sy)
                }

                Text("What you remember")
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.miMuted)
                    .position(x: 84 * sx, y: 12 * sy)

                ForEach(0..<4, id: \.self) { week in
                    Text("Week \(week + 1)")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundStyle(Color.miMuted)
                        .position(x: (68 + CGFloat(week) * 70) * sx, y: 200 * sy)
                }
            }
        }
        .aspectRatio(design.width / design.height, contentMode: .fit)
        .onAppear { drawn = true }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Illustration: with Micabo memory stays high, on your own it drops")
    }
}

// MARK: - 14 · Pinyin

struct PinyinStep: View {
    @EnvironmentObject private var flow: OnboardingState
    @State private var plays = 0

    var body: some View {
        OnboardingPage(
            eyebrow: String(localized: "Chinese in 60 seconds · 1/4"),
            title: String(localized: "Pinyin shows you how to say it")
        ) {
            VStack(spacing: 20) {
                VStack(spacing: 10) {
                    HStack(spacing: 18) {
                        syllable(pinyin: "nǐ", hanzi: "你")
                        syllable(pinyin: "hǎo", hanzi: "好")
                    }
                    Text("hello")
                        .font(.mi(17, .heavy))
                        .foregroundStyle(Color.miInk2)
                    Button {
                        plays += 1
                        Speaker.shared.say("你好")
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "speaker.wave.2.fill")
                                .symbolEffect(.bounce, value: plays)
                            Text("Tap to listen")
                        }
                        .font(.mi(14, .black))
                        .foregroundStyle(Color.miBlue)
                        .padding(.horizontal, 18)
                        .frame(height: 44)
                        .background(.white, in: Capsule())
                    }
                    .buttonStyle(PressableStyle())
                    .padding(.top, 6)
                }
                .padding(.vertical, 26)
                .frame(maxWidth: .infinity)
                .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                Callout(String(localized: "No new alphabet to learn first: pinyin uses letters you know, plus tone marks like ǐ and ǎ."))
            }
        } footer: {
            PrimaryButton(String(localized: "Next")) { flow.next() }
        }
    }

    private func syllable(pinyin: String, hanzi: String) -> some View {
        VStack(spacing: 2) {
            Text(pinyin)
                .font(.mi(24, .heavy))
                .foregroundStyle(Color.miBlue)
            Text(hanzi)
                .font(.hanzi(84))
                .foregroundStyle(Color.miInk)
        }
        .appearUp(delay: pinyin == "nǐ" ? 0.1 : 0.25)
    }
}

// MARK: - 15 · The 4 tones

struct Tone: Identifiable {
    let id: Int
    let pinyin: String
    let hanzi: String
    let meaning: String
    let color: Color

    /// Name of the illustration in the asset catalog.
    var art: String {
        switch id {
        case 1: return "ToneMother"
        case 2: return "ToneHemp"
        case 3: return "ToneHorse"
        default: return "ToneScold"
        }
    }

    static let all = [
        Tone(id: 1, pinyin: "mā", hanzi: "妈", meaning: String(localized: "mother"), color: .miBlue),
        Tone(id: 2, pinyin: "má", hanzi: "麻", meaning: String(localized: "hemp"), color: .miGreen),
        Tone(id: 3, pinyin: "mǎ", hanzi: "马", meaning: String(localized: "horse"), color: .miYellowDark),
        Tone(id: 4, pinyin: "mà", hanzi: "骂", meaning: String(localized: "to scold"), color: .miRed)
    ]
}

/// Pitch contour of one of the four tones, in a 64×26 box.
struct ToneContour: Shape {
    let tone: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        switch tone {
        case 1:
            path.move(to: CGPoint(x: 6, y: 6))
            path.addLine(to: CGPoint(x: 58, y: 6))
        case 2:
            path.move(to: CGPoint(x: 8, y: 22))
            path.addLine(to: CGPoint(x: 56, y: 4))
        case 3:
            path.move(to: CGPoint(x: 6, y: 8))
            path.addQuadCurve(to: CGPoint(x: 34, y: 22), control: CGPoint(x: 22, y: 26))
            path.addQuadCurve(to: CGPoint(x: 58, y: 4), control: CGPoint(x: 46, y: 18))
        default:
            path.move(to: CGPoint(x: 8, y: 4))
            path.addLine(to: CGPoint(x: 56, y: 22))
        }
        return path.applying(CGAffineTransform(scaleX: rect.width / 64, y: rect.height / 26))
    }
}

struct TonesStep: View {
    @EnvironmentObject private var flow: OnboardingState
    @State private var playing: Int?
    @State private var drawn = false

    var body: some View {
        OnboardingPage(
            eyebrow: String(localized: "Chinese in 60 seconds · 2/4"),
            title: String(localized: "4 tones, 4 meanings"),
            subtitle: String(localized: "Same sound, different pitch.")
        ) {
            VStack(spacing: 20) {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                    ForEach(Tone.all) { tone in
                        toneCard(tone)
                    }
                }
                Callout(String(localized: "Don’t worry: Micabo trains your ear one tone at a time."))
            }
        } footer: {
            PrimaryButton(String(localized: "Next")) { flow.next() }
        }
        .onAppear { drawn = true }
    }

    private func toneCard(_ tone: Tone) -> some View {
        let active = playing == tone.id
        return Button {
            Haptics.selection()
            playing = tone.id
            Speaker.shared.say(tone.hanzi)
        } label: {
            VStack(spacing: 4) {
                Image(tone.art)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 84, height: 84)
                    .padding(.bottom, 4)
                ToneContour(tone: tone.id)
                    .trim(from: 0, to: drawn ? 1 : 0)
                    .stroke(tone.color, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                    .frame(width: 64, height: 26)
                    .animation(.easeOut(duration: 0.6).delay(0.15 * Double(tone.id)), value: drawn)
                Text(tone.pinyin)
                    .font(.mi(26, .black))
                    .foregroundStyle(Color.miInk)
                HStack(spacing: 6) {
                    Text(tone.hanzi).font(.hanzi(18)).foregroundStyle(Color.miInk)
                    Text(tone.meaning).font(.mi(13, .bold)).foregroundStyle(Color.miMuted)
                }
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.miBlue)
                    .symbolEffect(.bounce, value: active)
                    .padding(.top, 2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(active ? Color.miBlueSoft : .white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(active ? Color.miBlue : Color.miLine, lineWidth: active ? 3 : 2)
            }
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.97, haptic: false))
        .animation(.miSnappy, value: active)
        .accessibilityLabel("\(tone.pinyin), \(tone.meaning), tone \(tone.id)")
    }
}

// MARK: - 16 · Characters are pictures

struct PicturesStep: View {
    @EnvironmentObject private var flow: OnboardingState
    @State private var solved = false
    @State private var wrong: Set<String> = []
    @State private var shakes = 0

    private let answers = ["人", "大", "口"]

    var body: some View {
        OnboardingPage(
            eyebrow: String(localized: "Chinese in 60 seconds · 3/4"),
            title: String(localized: "Characters started as pictures"),
            subtitle: String(localized: "Which one means “person”?")
        ) {
            VStack(spacing: 16) {
                PersonPictograph()
                    .frame(width: 120, height: 110)
                    .frame(maxWidth: .infinity)
                    .frame(height: 130)
                    .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                HStack(spacing: 12) {
                    ForEach(answers, id: \.self) { answer in
                        answerCard(answer)
                    }
                }
                .shake(trigger: shakes)

                if solved {
                    Text("**Right!** 人 rén is a person walking. 大 dà is a person with arms wide: big. 口 kǒu is an open mouth.")
                        .font(.mi(14, .semibold))
                        .foregroundStyle(Color.miGreenDeep)
                        .lineSpacing(3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(Color.miGreenSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .transition(.opacity.combined(with: .offset(y: 12)))
                }
            }
        } footer: {
            PrimaryButton(String(localized: "Next")) { flow.next() }
                .disabled(!solved)
        }
    }

    private func answerCard(_ answer: String) -> some View {
        let correct = solved && answer == "人"
        let missed = wrong.contains(answer)
        return Button {
            pick(answer)
        } label: {
            Text(answer)
                .font(.hanzi(46))
                .foregroundStyle(missed ? Color.miFaint : Color.miInk)
                .frame(maxWidth: .infinity)
                .frame(height: 96)
                .background(correct ? Color.miGreenSoft : .white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(correct ? Color.miGreenDark : Color.miLine, lineWidth: correct ? 3 : 2)
                }
                .overlay(alignment: .topTrailing) {
                    if correct {
                        CheckMark(size: 22, color: .miGreenDark)
                            .padding(8)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.96, haptic: false))
        .disabled(solved)
    }

    private func pick(_ answer: String) {
        if answer == "人" {
            Haptics.success()
            Speaker.shared.say("人")
            withAnimation(.miBouncy) { solved = true }
        } else {
            Haptics.error()
            wrong.insert(answer)
            withAnimation(.linear(duration: 0.4)) { shakes += 1 }
        }
    }
}

/// A walking figure: the picture behind 人.
private struct PersonPictograph: View {
    @State private var drawn = false

    var body: some View {
        ZStack {
            DesignShape(designSize: CGSize(width: 120, height: 110)) { path in
                path.addEllipse(in: CGRect(x: 53, y: 5, width: 22, height: 22))
            }
            .fill(Color.miInk)
            .scaleEffect(drawn ? 1 : 0.4)
            .opacity(drawn ? 1 : 0)
            .animation(.miBouncy, value: drawn)

            DesignShape(designSize: CGSize(width: 120, height: 110)) { path in
                path.move(to: CGPoint(x: 64, y: 30))
                path.addCurve(to: CGPoint(x: 24, y: 100), control1: CGPoint(x: 60, y: 52), control2: CGPoint(x: 46, y: 78))
                path.move(to: CGPoint(x: 64, y: 30))
                path.addCurve(to: CGPoint(x: 100, y: 100), control1: CGPoint(x: 68, y: 56), control2: CGPoint(x: 80, y: 80))
            }
            .trim(from: 0, to: drawn ? 1 : 0)
            .stroke(Color.miInk, style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
            .animation(.easeOut(duration: 0.9).delay(0.2), value: drawn)
        }
        .onAppear { drawn = true }
        .accessibilityHidden(true)
    }
}

// MARK: - 17 · Trace 人

struct TraceStep: View {
    @EnvironmentObject private var flow: OnboardingState
    @State private var strokes: [[CGPoint]] = []
    @State private var demo = 0

    var body: some View {
        OnboardingPage(
            eyebrow: String(localized: "Chinese in 60 seconds · 4/4"),
            title: String(localized: "Trace your first character"),
            subtitle: String(localized: "人 rén · person · 2 strokes"),
            scrolls: false
        ) {
            VStack(spacing: 16) {
                TraceBoard(character: "人", strokes: $strokes, demoTrigger: demo)
                    .frame(maxWidth: 280)
                    .overlay(alignment: .topLeading) {
                        Text("\(min(strokes.count + 1, 2))")
                            .font(.mi(13, .black))
                            .foregroundStyle(.white)
                            .frame(width: 26, height: 26)
                            .background(Color.miRed, in: Circle())
                            .padding(10)
                            .contentTransition(.numericText())
                            .animation(.miSnappy, value: strokes.count)
                            .accessibilityHidden(true)
                    }

                HStack(spacing: 10) {
                    pill(String(localized: "Show me"), icon: "play.fill") {
                        demo += 1
                    }
                    if !strokes.isEmpty {
                        pill(String(localized: "Clear"), icon: "arrow.uturn.backward") {
                            strokes.removeAll()
                        }
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                .animation(.miSnappy, value: strokes.isEmpty)
            }
            .frame(maxWidth: .infinity)
        } footer: {
            PrimaryButton(String(localized: "Done")) {
                Haptics.success()
                flow.next()
            }
        }
    }

    private func pill(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 12, weight: .black))
                Text(title).font(.mi(14, .black))
            }
            .foregroundStyle(Color.miBlue)
            .padding(.horizontal, 16)
            .frame(height: 44)
            .background(Color.miBlueSoft, in: Capsule())
        }
        .buttonStyle(PressableStyle())
    }
}
