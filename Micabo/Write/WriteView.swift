import SwiftUI

struct WriteCharacter: Identifiable, Hashable {
    enum Stage { case mastered, practising, new, locked }

    let hanzi: String
    let pinyin: String
    var meaning = ""
    var strokes = 6
    let stage: Stage

    var id: String { hanzi }

    /// Placeholder set until the character catalogue exists.
    static let featured = WriteCharacter(hanzi: "碗", pinyin: "wǎn", meaning: "bowl", strokes: 13, stage: .new)

    static let samples: [WriteCharacter] = [
        WriteCharacter(hanzi: "你", pinyin: "nǐ", meaning: "you", strokes: 7, stage: .mastered),
        WriteCharacter(hanzi: "好", pinyin: "hǎo", meaning: "good", strokes: 6, stage: .mastered),
        WriteCharacter(hanzi: "我", pinyin: "wǒ", meaning: "I, me", strokes: 7, stage: .mastered),
        WriteCharacter(hanzi: "一", pinyin: "yī", meaning: "one", strokes: 1, stage: .mastered),
        WriteCharacter(hanzi: "要", pinyin: "yào", meaning: "to want", strokes: 9, stage: .practising),
        WriteCharacter(hanzi: "茶", pinyin: "chá", meaning: "tea", strokes: 9, stage: .practising),
        WriteCharacter(hanzi: "米", pinyin: "mǐ", meaning: "rice", strokes: 6, stage: .practising),
        WriteCharacter(hanzi: "饭", pinyin: "fàn", meaning: "meal", strokes: 7, stage: .practising),
        featured,
        WriteCharacter(hanzi: "面", pinyin: "miàn", meaning: "noodles", strokes: 9, stage: .new),
        WriteCharacter(hanzi: "吃", pinyin: "chī", meaning: "to eat", strokes: 6, stage: .new),
        WriteCharacter(hanzi: "喝", pinyin: "hē", meaning: "to drink", strokes: 12, stage: .new),
        WriteCharacter(hanzi: "买", pinyin: "mǎi", stage: .locked),
        WriteCharacter(hanzi: "卖", pinyin: "mài", stage: .locked),
        WriteCharacter(hanzi: "钱", pinyin: "qián", stage: .locked),
        WriteCharacter(hanzi: "多", pinyin: "duō", stage: .locked)
    ]
}

/// Write tab: the character collection and the entry point to tracing.
struct WriteView: View {
    @EnvironmentObject private var model: AppModel
    @State private var practising: WriteCharacter?
    @State private var lockedShakes = 0

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("12 of 150 HSK 1 characters")
                        .font(.mi(13, .bold))
                        .foregroundStyle(Color.miMuted)

                    featuredCard
                        .padding(.top, 14)
                        .appearUp(delay: 0.05)

                    HStack(alignment: .firstTextBaseline) {
                        Text("Your characters")
                            .font(.mi(18, .black))
                            .foregroundStyle(Color.miInk)
                        Spacer()
                        HStack(spacing: 10) {
                            legend("Mastered", .miGreen)
                            legend("Practising", .miYellow)
                            legend("New", .miBlue)
                        }
                    }
                    .padding(.top, 22)

                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(Array(WriteCharacter.samples.enumerated()), id: \.element.id) { index, character in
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

    private var featuredCard: some View {
        let character = WriteCharacter.featured
        return HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.white)
                TianGrid().padding(6)
                Text(character.hanzi)
                    .font(.hanzi(60))
                    .foregroundStyle(Color.miInk)
            }
            .frame(width: 96, height: 96)

            VStack(alignment: .leading, spacing: 2) {
                Eyebrow("From today's lesson")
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
    @State private var showGuide = true
    @State private var demo = 0

    private var finished: Bool { strokes.count >= character.strokes }

    private var tip: String {
        character.hanzi == "碗"
            ? "石 means stone, 宛 gives the sound wǎn. Start with the stone part."
            : "Go slowly. Following the stroke order makes characters easier to remember."
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                IconButton(systemName: "xmark", iconSize: 18, label: "Close") { dismiss() }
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
                    Eyebrow("Trace the strokes")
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

            TraceBoard(character: character.hanzi, showGuide: showGuide, strokes: $strokes, demoTrigger: demo)
                .frame(maxWidth: 320)
                .padding(.horizontal, 24)
                .padding(.top, 16)

            HStack(spacing: 28) {
                control("Show me", symbol: "play.fill", fill: .miBlueSoft, ink: .miBlue) {
                    demo += 1
                }
                control("Undo", symbol: "arrow.uturn.backward", fill: .miFill, ink: .miInk2) {
                    if !strokes.isEmpty { strokes.removeLast() }
                }
                .disabled(strokes.isEmpty)
                .opacity(strokes.isEmpty ? 0.5 : 1)
                control(showGuide ? "Hide guide" : "Show guide", symbol: showGuide ? "eye.slash" : "eye", fill: .miFill, ink: .miInk2) {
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

            PrimaryButton(finished ? "Done" : "Finish later", kind: finished ? .blue : .muted) {
                if finished { Haptics.success() }
                dismiss()
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
            .animation(.miSnappy, value: finished)
        }
        .background(Color.white)
        .onChange(of: finished) { _, done in
            if done { Haptics.success() }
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
