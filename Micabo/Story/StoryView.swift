import SwiftUI

/// The short illustrated story that closes a chapter: one sentence per page, then
/// two questions on what happened. It only uses words the chapter has taught.
struct StoryView: View {
    let chapter: Chapter
    let story: Story

    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0
    @State private var showMeaning = false
    @State private var picked: Int? = nil
    @State private var correct = 0
    @State private var earned = 0
    @State private var confirmQuit = false

    private var total: Int { story.lines.count + story.questions.count }
    private var isEnd: Bool { page >= total }
    private var line: StoryLine? { story.lines.indices.contains(page) ? story.lines[page] : nil }
    private var question: StoryQuestion? {
        let index = page - story.lines.count
        return story.questions.indices.contains(index) ? story.questions[index] : nil
    }

    var body: some View {
        VStack(spacing: 0) {
            if isEnd {
                endScreen
            } else {
                topBar
                ScrollView {
                    Group {
                        if let line {
                            linePage(line)
                        } else if let question {
                            questionPage(question)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 18)
                    .padding(.bottom, 24)
                    .id(page)
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .opacity
                    ))
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton(buttonTitle, action: next)
                .disabled(question != nil && picked == nil)
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 12)
                .background(Color.white)
        }
        .onAppear { speakCurrent() }
        .confirmationDialog("Leave the story?", isPresented: $confirmQuit, titleVisibility: .visible) {
            Button("Leave", role: .destructive) { dismiss() }
            Button("Keep reading", role: .cancel) {}
        }
    }

    private var buttonTitle: String {
        if isEnd { return String(localized: "Continue") }
        if page == story.lines.count - 1 { return String(localized: "Answer the questions") }
        return String(localized: "Continue")
    }

    // MARK: Chrome

    private var topBar: some View {
        HStack(spacing: 12) {
            IconButton(systemName: "xmark", label: String(localized: "Close")) {
                confirmQuit = true
            }
            ProgressBar(value: Double(page) / Double(max(total, 1)), height: 10)
        }
        .padding(.leading, 12)
        .padding(.trailing, 24)
        .padding(.top, 6)
    }

    // MARK: Pages

    private func linePage(_ line: StoryLine) -> some View {
        VStack(spacing: 0) {
            Eyebrow(String(localized: "Story · \(page + 1) of \(story.lines.count)"))
            Text(story.title)
                .font(.mi(22, .black))
                .foregroundStyle(Color.miInk)
                .multilineTextAlignment(.center)
                .padding(.top, 4)

            WordArt(word: Word(hanzi: line.hanzi, pinyin: line.pinyin, meaning: line.meaning, tone: 0, art: line.art ?? "mika:happy"), size: 210)
                .cardBorder(radius: 50)
                .padding(.top, 20)
                .appearPop(delay: 0.05)

            Text(line.hanzi)
                .font(.hanzi(30))
                .foregroundStyle(Color.miInk)
                .multilineTextAlignment(.center)
                .padding(.top, 22)
            Text(line.pinyin)
                .font(.mi(16, .bold))
                .foregroundStyle(Color.miBlue)
                .multilineTextAlignment(.center)
                .padding(.top, 6)

            HStack(spacing: 10) {
                SpeakButton(text: line.hanzi, size: 44)
                Button {
                    Haptics.selection()
                    withAnimation(.miSnappy) { showMeaning.toggle() }
                } label: {
                    Text(showMeaning ? line.meaning : String(localized: "Show the translation"))
                        .font(.mi(15, .bold))
                        .foregroundStyle(showMeaning ? Color.miInk : Color.miMuted)
                        .multilineTextAlignment(.leading)
                        .padding(.horizontal, 16)
                        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                        .background(Color.miFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(PressableStyle(scale: 0.98, haptic: false))
            }
            .padding(.top, 20)
        }
        .frame(maxWidth: .infinity)
    }

    private func questionPage(_ question: StoryQuestion) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Eyebrow(String(localized: "Did you follow?"))
            Text(question.prompt)
                .font(.mi(24, .black))
                .foregroundStyle(Color.miInk)
                .padding(.top, 6)

            VStack(spacing: 10) {
                ForEach(question.options.indices, id: \.self) { index in
                    optionButton(question, index: index)
                }
            }
            .padding(.top, 22)

            if let picked {
                HStack(spacing: 10) {
                    Mika(mood: picked == question.answer ? .bravo : .oops, width: 56)
                    Text(picked == question.answer ? "That’s it!" : "Not quite: it was “\(question.options[question.answer])”.")
                        .font(.mi(15, .bold))
                        .foregroundStyle(Color.miInk2)
                }
                .padding(.top, 20)
                .appearUp()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func optionButton(_ question: StoryQuestion, index: Int) -> some View {
        let isAnswer = index == question.answer
        let isPicked = picked == index
        let revealed = picked != nil
        let border: Color = revealed && isAnswer ? .miGreen : (isPicked ? .miRed : .miLine)
        let fill: Color = revealed && isAnswer ? .miGreenSoft : (isPicked ? .miRedSoft : .white)
        return Button {
            guard picked == nil else { return }
            if isAnswer {
                correct += 1
                Haptics.success()
            } else {
                Haptics.error()
            }
            model.recordActivity()
            withAnimation(.miSnappy) { picked = index }
        } label: {
            Text(question.options[index])
                .font(.mi(17, .heavy))
                .foregroundStyle(Color.miInk)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 18)
                .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
                .background(fill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(border, lineWidth: revealed && (isAnswer || isPicked) ? 3 : 2)
                }
                .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.98, haptic: false))
    }

    // MARK: End

    private var endScreen: some View {
        ScrollView {
            VStack(spacing: 0) {
                CelebrationHero(
                    top: .miOrange,
                    bottom: Color(hex: 0xE8590C),
                    stars: CelebrationHero<Mika>.stars(correct: correct, total: story.questions.count),
                    title: correct == story.questions.count ? String(localized: "You read it all!") : String(localized: "Story read!"),
                    hanzi: "真不错！",
                    subtitle: String(localized: "Zhēn búcuò · Your first lines of real Chinese")
                ) {
                    Mika(mood: .bravo, width: 150)
                        .appearPop(delay: 0.05)
                }

                VStack(spacing: 0) {
                    HStack(spacing: 10) {
                        RewardTile(symbol: "text.book.closed.fill", tint: .miOrange, fill: .miOrangeSoft, value: story.lines.count, label: String(localized: "sentences"), delay: 0.45)
                        RewardTile(symbol: "checkmark", tint: .miGreen, fill: .miGreenSoft, value: correct, suffix: "/\(story.questions.count)", label: String(localized: "questions"), delay: 0.55)
                        RewardTile(symbol: "diamond.fill", tint: .miBlue, fill: .miBlueSoft, value: earned, prefix: "+", label: String(localized: "points"), delay: 0.65)
                    }
                    .padding(.top, 20)

                    HStack {
                        Eyebrow(story.title)
                        Spacer()
                    }
                    .padding(.top, 22)
                    .appearUp(delay: 0.75)

                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(story.lines.indices, id: \.self) { index in
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(story.lines[index].hanzi)
                                        .font(.hanzi(17))
                                        .foregroundStyle(Color.miInk)
                                    Text(story.lines[index].meaning)
                                        .font(.mi(13, .semibold))
                                        .foregroundStyle(Color.miMuted)
                                }
                                Spacer(minLength: 0)
                                SpeakButton(text: story.lines[index].hanzi)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            if index < story.lines.count - 1 {
                                Divider().overlay(Color.miLine).padding(.leading, 14)
                            }
                        }
                    }
                    .cardBorder(radius: 20)
                    .padding(.top, 10)
                    .appearUp(delay: 0.8)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(alignment: .top) {
            Color.miOrange
                .frame(height: 320)
                .ignoresSafeArea(edges: .top)
        }
    }

    // MARK: Flow

    private func speakCurrent() {
        if let line { Speaker.shared.say(line.hanzi) }
    }

    private func next() {
        if isEnd {
            dismiss()
            return
        }
        Haptics.tap()
        withAnimation(.miSnappy) {
            page += 1
            showMeaning = false
            picked = nil
        }
        if isEnd {
            earned = model.finishStory(chapter.id)
            Haptics.success()
        } else {
            speakCurrent()
        }
    }
}

/// Mika's culture note: a short card to read, with nothing to answer.
struct CultureNoteView: View {
    let chapter: Chapter
    let note: CultureNote

    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var sway = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let icons = ["lightbulb.fill", "sparkles", "heart.fill", "star.fill"]
    private let tints: [Color] = [.miOrange, .miBlue, .miRed, .miGreen]
    private let fills: [Color] = [.miOrangeSoft, .miBlueSoft, .miRedSoft, .miGreenSoft]

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                header

                VStack(alignment: .leading, spacing: 12) {
                    ForEach(note.body.indices, id: \.self) { index in
                        paragraph(note.body[index], index: index)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 22)
                .padding(.bottom, 24)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(alignment: .top) {
            Color.miYellowSoft
                .frame(height: 280)
                .ignoresSafeArea(edges: .top)
        }
        .background(Color.white)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton(String(localized: "Good to know!"), icon: "hand.thumbsup.fill") {
                Haptics.success()
                model.notesRead.insert(chapter.id)
                dismiss()
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 12)
            .background(Color.white)
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { sway = true }
        }
    }

    private var header: some View {
        VStack(spacing: 0) {
            Text("DID YOU KNOW?")
                .font(.mi(12, .black))
                .tracking(1.2)
                .foregroundStyle(Color.miYellowInk)
                .padding(.horizontal, 12)
                .frame(height: 28)
                .background(Color.miYellow, in: Capsule())
                .appearPop(delay: 0.05)

            ZStack {
                Image(systemName: "sparkle")
                    .font(.system(size: 22, weight: .black))
                    .foregroundStyle(Color.miYellowDark)
                    .scaleEffect(sway ? 1.15 : 0.75)
                    .offset(x: -118, y: -44)
                Image(systemName: "sparkle")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(Color.miOrange)
                    .scaleEffect(sway ? 0.8 : 1.2)
                    .offset(x: 124, y: -52)

                Button {
                    if note.glyph.unicodeScalars.contains(where: { !$0.isASCII }) {
                        Speaker.shared.say(note.glyph)
                    }
                } label: {
                    Text(note.glyph)
                        .font(.hanzi(58))
                        .foregroundStyle(.white)
                        .minimumScaleFactor(0.4)
                        .lineLimit(1)
                        .padding(8)
                        .frame(width: 116, height: 116)
                        .background(Color.miBlue, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
                        .shadow(color: Color.miBlue.opacity(0.3), radius: 14, y: 8)
                        .rotationEffect(.degrees(sway ? -5 : -9))
                }
                .buttonStyle(PressableStyle(scale: 0.94))
                .offset(x: -34)
                .accessibilityLabel("Play \(note.glyph)")

                Mika(mood: .wink, width: 104)
                    .rotationEffect(.degrees(sway ? 4 : -2))
                    .offset(x: 62, y: 22)
            }
            .frame(height: 150)
            .padding(.top, 14)
            .appearPop(delay: 0.1)

            Text(note.pinyin)
                .font(.mi(15, .heavy))
                .foregroundStyle(Color.miBlue)
                .padding(.top, 14)
            Text(note.title)
                .font(.mi(28, .black))
                .foregroundStyle(Color.miInk)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 2)
                .appearUp(delay: 0.2)
        }
        .padding(.top, 26)
        .padding(.bottom, 26)
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
        .background(Color.miYellowSoft)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 40, bottomTrailingRadius: 40, style: .continuous))
    }

    private func paragraph(_ text: String, index: Int) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icons[index % icons.count])
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(tints[index % tints.count], in: Circle())
            Text(text)
                .font(.mi(16, .semibold))
                .foregroundStyle(Color.miInk)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(fills[index % fills.count], in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .appearUp(delay: 0.3 + Double(index) * 0.1)
    }
}
