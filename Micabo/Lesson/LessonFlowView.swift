import SwiftUI

/// What the bottom panel says after an answer.
struct LessonFeedback: Equatable {
    enum Kind { case correct, almost, wrong }

    let kind: Kind
    let title: String
    var phrase: String? = nil
    var pinyin: String? = nil
    var message: String? = nil
    let primary: String
    var secondary: String? = nil
}

/// A sample lesson with three exercise types and a completion screen.
/// The exercises are hard-coded: replace them with real lesson data.
struct LessonFlowView: View {
    enum Stage: Int { case listen, build, speak, complete }

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var model: AppModel
    @State private var stage: Stage = .listen
    @State private var feedback: LessonFeedback?
    @State private var speakAttempts = 0
    @State private var confirmQuit = false

    private var progress: Double {
        switch stage {
        case .listen: return 0.2
        case .build: return 0.5
        case .speak: return 0.8
        case .complete: return 1
        }
    }

    private var counter: String {
        switch stage {
        case .listen: return "2/10"
        case .build: return "5/10"
        case .speak: return "8/10"
        case .complete: return "10/10"
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.white.ignoresSafeArea()

            if stage == .complete {
                LessonCompleteView {
                    dismiss()
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else {
                VStack(spacing: 0) {
                    header
                    ZStack {
                        exercise
                            .id(stage)
                            .transition(.asymmetric(
                                insertion: .opacity.combined(with: .offset(x: 44)),
                                removal: .opacity
                            ))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }

            if let feedback {
                Color.miInk.opacity(0.35)
                    .ignoresSafeArea()
                    .transition(.opacity)
                FeedbackPanel(feedback: feedback, onPrimary: primaryTapped, onSecondary: secondaryTapped)
                    .transition(.move(edge: .bottom))
                    .zIndex(1)
            }
        }
        .confirmationDialog("Quit this lesson?", isPresented: $confirmQuit, titleVisibility: .visible) {
            Button("Quit lesson", role: .destructive) { dismiss() }
            Button("Keep learning", role: .cancel) {}
        } message: {
            Text("You’ll lose your progress in this lesson.")
        }
        .interactiveDismissDisabled()
    }

    private var header: some View {
        HStack(spacing: 8) {
            IconButton(systemName: "xmark", iconSize: 18, label: "Close lesson") {
                confirmQuit = true
            }
            ProgressBar(value: progress)
            Text(counter)
                .font(.mi(13, .heavy))
                .foregroundStyle(Color.miMuted)
                .monospacedDigit()
                .frame(minWidth: 44)
                .contentTransition(.numericText())
        }
        .padding(.horizontal, 12)
        .frame(height: 48)
    }

    @ViewBuilder
    private var exercise: some View {
        switch stage {
        case .listen:
            ListenExercise(onResult: show)
        case .build:
            BuildExercise(onResult: show)
        case .speak:
            SpeakExercise(attempt: speakAttempts, onResult: show)
        case .complete:
            EmptyView()
        }
    }

    private func show(_ result: LessonFeedback) {
        switch result.kind {
        case .correct: Haptics.success()
        case .almost: Haptics.warning()
        case .wrong: Haptics.error()
        }
        withAnimation(.miSmooth) { feedback = result }
    }

    private func primaryTapped() {
        let wasRetry = feedback?.kind == .almost
        withAnimation(.miSmooth) { feedback = nil }
        if wasRetry {
            speakAttempts += 1
        } else {
            advance()
        }
    }

    private func secondaryTapped() {
        withAnimation(.miSmooth) { feedback = nil }
        advance()
    }

    private func advance() {
        guard let next = Stage(rawValue: stage.rawValue + 1) else { return }
        withAnimation(.miSmooth) { stage = next }
        if next == .complete {
            Haptics.success()
            withAnimation(.miSmooth.delay(0.6)) {
                model.gems += 20
                model.streak = max(model.streak, 13)
            }
        }
    }
}

// MARK: - Feedback panel

struct FeedbackPanel: View {
    let feedback: LessonFeedback
    let onPrimary: () -> Void
    let onSecondary: () -> Void

    private var positive: Bool { feedback.kind == .correct }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: positive ? "checkmark" : "exclamationmark")
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(positive ? Color.miGreenDark : Color.miRedDark, in: Circle())
                    .appearPop(delay: 0.1)
                Text(feedback.title)
                    .font(.mi(24, .black))
                    .foregroundStyle(positive ? Color.miGreenDeep : Color.miRedDeep)
            }

            if feedback.phrase != nil || feedback.pinyin != nil {
                VStack(alignment: .leading, spacing: 3) {
                    if let phrase = feedback.phrase {
                        Text(phrase)
                            .font(.hanzi(20))
                            .foregroundStyle(Color.miInk)
                    }
                    if let pinyin = feedback.pinyin {
                        Text(pinyin)
                            .font(.mi(14, .heavy))
                            .foregroundStyle(positive ? Color.miGreenDeep : Color.miRedDeep)
                    }
                    if let message = feedback.message {
                        Text(message)
                            .font(.mi(13, .semibold))
                            .foregroundStyle(Color.miInk2)
                            .padding(.top, 3)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else if let message = feedback.message {
                Text(message)
                    .font(.mi(15, .semibold))
                    .foregroundStyle(Color(hex: 0x5C1712))
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 2) {
                PrimaryButton(feedback.primary, kind: positive ? .green : .red, action: onPrimary)
                if let secondary = feedback.secondary {
                    LinkButton(secondary, color: .miRedDeep, action: onSecondary)
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 22)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous)
                .fill(positive ? Color.miGreenSoft : Color.miRedSoft)
                .ignoresSafeArea(edges: .bottom)
        }
        .accessibilityAddTraits(.isModal)
    }
}

// MARK: - Exercise scaffold

private struct ExercisePage<Content: View>: View {
    let eyebrow: String
    let title: String
    var action: String? = nil
    var actionEnabled = true
    var onAction: () -> Void = {}
    @ViewBuilder var content: () -> Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Eyebrow(eyebrow)
                Text(title)
                    .font(.mi(26, .black))
                    .foregroundStyle(Color.miInk)
                    .padding(.top, 4)
                    .accessibilityAddTraits(.isHeader)
                content()
                    .padding(.top, 22)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.top, 18)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let action {
                PrimaryButton(action, action: onAction)
                    .disabled(!actionEnabled)
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
                    .padding(.bottom, 12)
                    .background(Color.white)
            }
        }
    }
}

// MARK: - 1 · Listen and choose

private struct ListenExercise: View {
    let onResult: (LessonFeedback) -> Void

    private struct Option: Identifiable {
        let id: Int
        let label: String
        let symbol: String?
        let tint: Color
    }

    private let options = [
        Option(id: 0, label: "noodles", symbol: nil, tint: .miBlue),
        Option(id: 1, label: "rice", symbol: "circle.grid.3x3.fill", tint: .miFaint),
        Option(id: 2, label: "tea", symbol: "cup.and.saucer.fill", tint: .miGreen),
        Option(id: 3, label: "dumplings", symbol: "takeoutbag.and.cup.and.straw.fill", tint: .miYellow)
    ]

    @State private var selection: Int? = nil
    @State private var plays = 0

    var body: some View {
        ExercisePage(
            eyebrow: "Listening",
            title: "Tap what you hear",
            action: "Check",
            actionEnabled: selection != nil,
            onAction: check
        ) {
            VStack(spacing: 26) {
                HStack(spacing: 16) {
                    Button {
                        play(slow: false)
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 40, weight: .semibold))
                            .foregroundStyle(.white)
                            .symbolEffect(.bounce, value: plays)
                            .frame(width: 112, height: 112)
                            .background(Color.miBlue, in: Circle())
                            .shadow(color: Color.miBlue.opacity(0.3), radius: 14, y: 8)
                    }
                    .buttonStyle(PressableStyle(scale: 0.93))
                    .accessibilityLabel("Play audio")

                    Button {
                        play(slow: true)
                    } label: {
                        Text("0.5×")
                            .font(.mi(14, .black))
                            .foregroundStyle(Color.miBlue)
                            .frame(width: 56, height: 56)
                            .background(.white, in: Circle())
                            .overlay { Circle().strokeBorder(Color.miLine, lineWidth: 2) }
                    }
                    .buttonStyle(PressableStyle(scale: 0.93))
                    .accessibilityLabel("Play slowly")
                }
                .frame(maxWidth: .infinity)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                    ForEach(options) { option in
                        optionCard(option)
                    }
                }
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { play(slow: false) }
        }
    }

    private func optionCard(_ option: Option) -> some View {
        let selected = selection == option.id
        return Button {
            Haptics.selection()
            selection = option.id
        } label: {
            VStack(spacing: 8) {
                Group {
                    if let symbol = option.symbol {
                        Image(systemName: symbol)
                            .font(.system(size: 34))
                            .foregroundStyle(option.tint)
                    } else {
                        BowlIllustration()
                    }
                }
                .frame(height: 52)
                Text(option.label)
                    .font(.mi(16, .heavy))
                    .foregroundStyle(Color.miInk)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(selected ? Color.miBlueSoft : .white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(selected ? Color.miBlue : Color.miLine, lineWidth: selected ? 3 : 2)
            }
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.97, haptic: false))
        .animation(.miSnappy, value: selected)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func play(slow: Bool) {
        plays += 1
        Speaker.shared.say("面条", slow: slow)
    }

    private func check() {
        if selection == 0 {
            onResult(LessonFeedback(kind: .correct, title: "Correct!", phrase: "面条", pinyin: "miàntiáo", message: "noodles", primary: "Continue"))
        } else {
            onResult(LessonFeedback(kind: .wrong, title: "Not quite", phrase: "面条", pinyin: "miàntiáo", message: "It means noodles. You’ll see it again in Review.", primary: "Got it"))
        }
    }
}

// MARK: - 2 · Build the sentence

private struct BuildExercise: View {
    let onResult: (LessonFeedback) -> Void

    private let bank = ["碗", "我", "喝", "面", "一", "茶", "要"]
    private let answer = "我要一碗面"

    @State private var chosen: [Int] = []
    @Namespace private var tiles

    var body: some View {
        ExercisePage(
            eyebrow: "Build the sentence",
            title: "Translate this",
            action: "Check",
            actionEnabled: !chosen.isEmpty,
            onAction: check
        ) {
            VStack(alignment: .leading, spacing: 22) {
                HStack(spacing: 12) {
                    SpeakButton(text: answer, size: 40, background: .miBlue, foreground: .white)
                    Text("I'd like a bowl of noodles.")
                        .font(.mi(18, .heavy))
                        .foregroundStyle(Color.miInk)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                FlowLayout(spacing: 8) {
                    ForEach(chosen, id: \.self) { index in
                        tile(index, placed: true)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
                .background(alignment: .bottom) {
                    VStack(spacing: 55) {
                        Rectangle().fill(Color.miLine).frame(height: 2)
                        Rectangle().fill(Color.miLine).frame(height: 2)
                    }
                }

                FlowLayout(spacing: 8, centered: true) {
                    ForEach(bank.indices, id: \.self) { index in
                        if chosen.contains(index) {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.miFill)
                                .frame(width: 52, height: 48)
                        } else {
                            tile(index, placed: false)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func tile(_ index: Int, placed: Bool) -> some View {
        Button {
            Haptics.impact(.light)
            Speaker.shared.say(bank[index])
            withAnimation(.miSnappy) {
                if placed {
                    chosen.removeAll { $0 == index }
                } else {
                    chosen.append(index)
                }
            }
        } label: {
            Text(bank[index])
                .font(.hanzi(22))
                .foregroundStyle(Color.miInk)
                .frame(width: 52, height: 48)
                .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.miLine, lineWidth: 2)
                }
                .shadow(color: Color.miInk.opacity(0.06), radius: 0, y: 2)
        }
        .buttonStyle(PressableStyle(scale: 0.92, haptic: false))
        .matchedGeometryEffect(id: index, in: tiles)
    }

    private func check() {
        let built = chosen.map { bank[$0] }.joined()
        if built == answer {
            onResult(LessonFeedback(
                kind: .correct,
                title: "Correct!",
                phrase: "我要一碗面。",
                pinyin: "Wǒ yào yì wǎn miàn",
                message: "Tip: 碗 wǎn is a measure word, like “a bowl of”.",
                primary: "Continue"
            ))
        } else {
            onResult(LessonFeedback(
                kind: .wrong,
                title: "Not quite",
                phrase: "我要一碗面。",
                pinyin: "Wǒ yào yì wǎn miàn",
                message: "Word order: I · want · one · bowl · noodles.",
                primary: "Got it"
            ))
        }
    }
}

// MARK: - 3 · Say the tone

private struct SpeakExercise: View {
    /// Number of tries so far. The first try is "almost", the next one passes (mock scoring).
    let attempt: Int
    let onResult: (LessonFeedback) -> Void

    @State private var recording = false
    @State private var heard = false
    @State private var ripple = false

    var body: some View {
        ExercisePage(eyebrow: "Speaking", title: "Say it out loud") {
            VStack(spacing: 28) {
                VStack(spacing: 4) {
                    Text("碗")
                        .font(.hanzi(72))
                        .foregroundStyle(Color.miInk)
                    Text("wǎn")
                        .font(.mi(24, .black))
                        .foregroundStyle(Color.miInk)
                    Text("bowl · 3rd tone")
                        .font(.mi(14, .bold))
                        .foregroundStyle(Color.miMuted)
                    toneChart
                        .padding(.top, 10)
                    HStack(spacing: 16) {
                        legend("Target", .miBlue)
                        legend("You", .miOrange)
                    }
                    .padding(.top, 4)
                }
                .padding(18)
                .frame(maxWidth: .infinity)
                .cardBorder(radius: 24, lineWidth: 2)

                recordButton
            }
        }
        .onChange(of: attempt) { _, _ in
            withAnimation(.easeOut(duration: 0.2)) { heard = false }
        }
    }

    private var toneChart: some View {
        ZStack {
            DesignShape(designSize: CGSize(width: 300, height: 96)) { path in
                for y in [20.0, 48.0, 76.0] {
                    path.move(to: CGPoint(x: 10, y: y))
                    path.addLine(to: CGPoint(x: 290, y: y))
                }
            }
            .stroke(Color(hex: 0xEEF2F5), lineWidth: 2)

            DesignShape(designSize: CGSize(width: 300, height: 96)) { path in
                path.move(to: CGPoint(x: 30, y: 40))
                path.addQuadCurve(to: CGPoint(x: 160, y: 80), control: CGPoint(x: 110, y: 92))
                path.addQuadCurve(to: CGPoint(x: 270, y: 22), control: CGPoint(x: 210, y: 68))
            }
            .stroke(Color.miBlue, style: StrokeStyle(lineWidth: 5, lineCap: .round))

            DesignShape(designSize: CGSize(width: 300, height: 96)) { path in
                path.move(to: CGPoint(x: 30, y: 34))
                path.addQuadCurve(to: CGPoint(x: 170, y: 70), control: CGPoint(x: 120, y: 52))
                path.addQuadCurve(to: CGPoint(x: 270, y: 86), control: CGPoint(x: 220, y: 88))
            }
            .trim(from: 0, to: heard ? 1 : 0)
            .stroke(Color.miOrange, style: StrokeStyle(lineWidth: 5, lineCap: .round, dash: [2, 9]))
        }
        .aspectRatio(300 / 96, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Target tone dips then rises")
    }

    private func legend(_ title: String, _ color: Color) -> some View {
        HStack(spacing: 6) {
            Capsule().fill(color).frame(width: 18, height: 4)
            Text(title)
                .font(.mi(12, .bold))
                .foregroundStyle(Color.miMuted)
        }
    }

    private var recordButton: some View {
        VStack(spacing: 10) {
            Button(action: record) {
                Image(systemName: recording ? "waveform" : "mic.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(.white)
                    .symbolEffect(.variableColor.iterative, isActive: recording)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 80, height: 80)
                    .background(recording ? Color.miRed : Color.miBlue, in: Circle())
                    .background {
                        Circle()
                            .fill(Color.miRed.opacity(0.25))
                            .scaleEffect(ripple ? 1.7 : 1)
                            .opacity(ripple ? 0 : (recording ? 1 : 0))
                    }
            }
            .buttonStyle(PressableStyle(scale: 0.92, haptic: false))
            .disabled(recording)
            .accessibilityLabel("Record")

            Text(recording ? "Listening…" : "Tap to speak")
                .font(.mi(13, .heavy))
                .foregroundStyle(Color.miMuted)
        }
        .frame(maxWidth: .infinity)
    }

    /// Mock recording: no microphone access yet. Plays a short "listening" state, then scores.
    private func record() {
        Haptics.impact(.medium)
        heard = false
        withAnimation(.miSnappy) { recording = true }
        withAnimation(.easeOut(duration: 1).repeatForever(autoreverses: false)) { ripple = true }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation(.miSnappy) {
                recording = false
                ripple = false
            }
            if attempt == 0 {
                withAnimation(.easeOut(duration: 0.7)) { heard = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    onResult(LessonFeedback(
                        kind: .almost,
                        title: "Almost!",
                        message: "Your voice went down. The 3rd tone dips low, then comes back up — like asking “huh?”",
                        primary: "Try again",
                        secondary: "Skip for now"
                    ))
                }
            } else {
                onResult(LessonFeedback(
                    kind: .correct,
                    title: "That’s it!",
                    phrase: "碗",
                    pinyin: "wǎn",
                    message: "Down, then back up. Nicely done.",
                    primary: "Continue"
                ))
            }
        }
    }
}

#Preview {
    LessonFlowView().environmentObject(AppModel())
}
