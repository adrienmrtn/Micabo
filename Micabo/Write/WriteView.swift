import SwiftUI

struct WriteCharacter: Identifiable, Hashable {
    enum Stage { case mastered, practising, new, locked }

    let hanzi: String
    let pinyin: String
    var meaning = ""
    var strokes = 6
    let stage: Stage

    var id: String { hanzi }

    /// Builds the entry for one character from the stroke data and the learner's practice count.
    static func make(_ hanzi: String, written: Int, unlocked: Bool) -> WriteCharacter {
        let data = StrokeStore.shared.strokes(for: hanzi)
        let stage: Stage
        if !unlocked {
            stage = .locked
        } else if written >= 3 {
            stage = .mastered
        } else if written >= 1 {
            stage = .practising
        } else {
            stage = .new
        }
        return WriteCharacter(
            hanzi: hanzi,
            pinyin: data?.pinyin ?? "",
            meaning: data?.meaning ?? "",
            strokes: data?.count ?? 1,
            stage: stage
        )
    }
}

/// Write tab: the character collection and the entry point to tracing.
struct WriteView: View {
    @EnvironmentObject private var model: AppModel
    @State private var practising: WriteCharacter?
    @State private var lockedShakes = 0

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)

    /// Unlocked characters, then the next few the course will teach.
    private var characters: [WriteCharacter] {
        let unlocked = model.learnedCharacters
        let upcoming = ContentStore.shared.writableCharacters.filter { !unlocked.contains($0) }.prefix(8)
        return unlocked.map { WriteCharacter.make($0, written: model.written[$0] ?? 0, unlocked: true) }
            + upcoming.map { WriteCharacter.make($0, written: 0, unlocked: false) }
    }

    /// The character to practise next: the least practised one, newest first on a tie.
    private var featured: WriteCharacter? {
        let unlocked = characters.filter { $0.stage != .locked }
        let fewest = unlocked.map { model.written[$0.hanzi] ?? 0 }.min() ?? 0
        return unlocked.last { (model.written[$0.hanzi] ?? 0) == fewest }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(model.learnedCharacters.count) of \(ContentStore.shared.writableCharacters.count) characters unlocked")
                        .font(.mi(13, .bold))
                        .foregroundStyle(Color.miMuted)

                    if let featured {
                        featuredCard(featured)
                            .padding(.top, 14)
                            .appearUp(delay: 0.05)
                    } else {
                        Text("Finish your first lesson to unlock your first character.")
                            .font(.mi(15, .bold))
                            .foregroundStyle(Color.miInk2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .padding(.top, 14)
                    }

                    HStack(alignment: .firstTextBaseline) {
                        Text("Your characters")
                            .font(.mi(18, .black))
                            .foregroundStyle(Color.miInk)
                        Spacer()
                        HStack(spacing: 10) {
                            legend(String(localized: "Mastered"), .miGreen)
                            legend(String(localized: "Practising"), .miYellow)
                            legend(String(localized: "New"), .miBlue)
                        }
                    }
                    .padding(.top, 22)

                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(Array(characters.enumerated()), id: \.element.id) { index, character in
                            cell(character)
                                .appearUp(delay: 0.1 + Double(index) * 0.02)
                        }
                    }
                    .padding(.top, 12)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Color.white)
            .navigationTitle("Write")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    StreakBadge(count: model.streak)
                }
            }
        }
        .fullScreenCover(item: $practising) { character in
            WritePracticeView(character: character)
        }
    }

    private func featuredCard(_ character: WriteCharacter) -> some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.white)
                TianGrid().padding(6)
                Text(character.hanzi)
                    .font(.hanzi(60))
                    .foregroundStyle(Color.miInk)
            }
            .frame(width: 96, height: 96)

            VStack(alignment: .leading, spacing: 2) {
                Eyebrow(character.stage == .new ? String(localized: "New character") : String(localized: "Keep practising"))
                Text("\(character.pinyin) · \(character.meaning)")
                    .font(.mi(20, .black))
                    .foregroundStyle(Color.miInk)
                Text("\(character.strokes) strokes")
                    .font(.mi(13, .semibold))
                    .foregroundStyle(Color.miMuted)
                Button {
                    practising = character
                } label: {
                    Text("Start tracing")
                        .font(.mi(14, .black))
                        .foregroundStyle(.white)
                        .frame(width: 140, height: 44)
                        .background(Color.miBlue, in: Capsule())
                }
                .buttonStyle(PressableStyle())
                .padding(.top, 6)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func legend(_ title: String, _ color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(title)
                .font(.mi(11, .bold))
                .foregroundStyle(Color.miMuted)
                .lineLimit(1)
        }
    }

    @ViewBuilder
    private func cell(_ character: WriteCharacter) -> some View {
        if character.stage == .locked {
            Button {
                Haptics.warning()
                withAnimation(.linear(duration: 0.4)) { lockedShakes += 1 }
            } label: {
                VStack(spacing: 4) {
                    Text(character.hanzi)
                        .font(.hanzi(26))
                        .foregroundStyle(Color(hex: 0xA3AFB8))
                    Image(systemName: "lock.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.miFaint)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 84)
                .background(Color.miFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
            .shake(trigger: lockedShakes)
            .accessibilityLabel("\(character.pinyin), locked")
        } else {
            let style = palette(character.stage)
            Button {
                practising = character
            } label: {
                VStack(spacing: 2) {
                    Text(character.hanzi)
                        .font(.hanzi(26))
                        .foregroundStyle(Color.miInk)
                    Text(character.pinyin)
                        .font(.mi(12, .heavy))
                        .foregroundStyle(style.ink)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 84)
                .background(style.fill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(style.border, lineWidth: 2)
                }
                .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(PressableStyle(scale: 0.94))
            .accessibilityLabel("\(character.pinyin), \(character.meaning)")
        }
    }

    private func palette(_ stage: WriteCharacter.Stage) -> (fill: Color, border: Color, ink: Color) {
        switch stage {
        case .mastered: return (.miGreenSoft, .miGreen, .miGreenDeep)
        case .practising: return (.miYellowPale, .miYellow, .miYellowInk)
        default: return (.miBlueSoft, .miBlue, .miBlueDeep)
        }
    }
}

/// Full-screen tracing practice for one character.
struct WritePracticeView: View {
    let character: WriteCharacter

    @Environment(\.dismiss) private var dismiss
    @State private var strokes: [[CGPoint]] = []
    @EnvironmentObject private var model: AppModel
    @State private var showGuide = true
    @State private var demo = 0
    @State private var misses = 0

    private var finished: Bool { strokes.count >= character.strokes }

    private var tip: String {
        if misses >= 3 {
            return String(localized: "Tap “Show me” to watch the order, then try again. The orange stroke is the one to draw next.")
        }
        return String(localized: "Draw the strokes in order. Each one snaps into place when it is right.")
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                IconButton(systemName: "xmark", iconSize: 18, label: String(localized: "Close")) { dismiss() }
                ProgressBar(value: Double(min(strokes.count, character.strokes)) / Double(max(character.strokes, 1)))
                Text("\(min(strokes.count, character.strokes))/\(character.strokes)")
                    .font(.mi(13, .heavy))
                    .foregroundStyle(Color.miMuted)
                    .monospacedDigit()
                    .frame(minWidth: 44)
                    .contentTransition(.numericText())
                    .animation(.miSnappy, value: strokes.count)
            }
            .padding(.horizontal, 12)
            .frame(height: 48)

            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Eyebrow(String(localized: "Trace the strokes"))
                    (Text(character.hanzi).font(.hanzi(26))
                        + Text(" \(character.pinyin) · \(character.meaning)").font(.mi(26, .black)))
                        .foregroundStyle(Color.miInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer()
                SpeakButton(text: character.hanzi, size: 44)
            }
            .padding(.horizontal, 24)
            .padding(.top, 14)

            TraceBoard(character: character.hanzi, showGuide: showGuide, strokes: $strokes, demoTrigger: demo) {
                misses += 1
            }
            .frame(maxWidth: 320)
                .padding(.horizontal, 24)
                .padding(.top, 16)

            HStack(spacing: 28) {
                control(String(localized: "Show me"), symbol: "play.fill", fill: .miBlueSoft, ink: .miBlue) {
                    demo += 1
                }
                control(String(localized: "Undo"), symbol: "arrow.uturn.backward", fill: .miFill, ink: .miInk2) {
                    if !strokes.isEmpty { strokes.removeLast() }
                }
                .disabled(strokes.isEmpty)
                .opacity(strokes.isEmpty ? 0.5 : 1)
                control(showGuide ? String(localized: "Hide guide") : String(localized: "Show guide"), symbol: showGuide ? "eye.slash" : "eye", fill: .miFill, ink: .miInk2) {
                    showGuide.toggle()
                }
            }
            .padding(.top, 16)

            Text(tip)
                .font(.mi(14, .bold))
                .foregroundStyle(Color.miYellowInk)
                .lineSpacing(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Color.miYellowPale, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 24)
                .padding(.top, 16)

            Spacer(minLength: 8)

            PrimaryButton(finished ? String(localized: "Done") : String(localized: "Finish later"), kind: finished ? .blue : .muted) {
                if finished { Haptics.success() }
                dismiss()
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
            .animation(.miSnappy, value: finished)
        }
        .background(Color.white)
        .onChange(of: finished) { _, done in
            if done {
                Haptics.success()
                model.markWritten(character.hanzi)
            }
        }
    }

    private func control(_ title: String, symbol: String, fill: Color, ink: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(ink)
                    .frame(width: 52, height: 52)
                    .background(fill, in: Circle())
                Text(title)
                    .font(.mi(12, .heavy))
                    .foregroundStyle(Color.miInk2)
            }
        }
        .buttonStyle(PressableStyle(scale: 0.92))
    }
}

#Preview {
    WriteView().environmentObject(AppModel())
}
