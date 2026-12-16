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
        if isEnd { return "Continue" }
        if page == story.lines.count - 1 { return "Answer the questions" }
        return "Continue"
    }

    // MARK: Chrome

    private var topBar: some View {
        HStack(spacing: 12) {
            IconButton(systemName: "xmark", label: "Close") {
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
            Eyebrow("Story · \(page + 1) of \(story.lines.count)")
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
                    Text(showMeaning ? line.meaning : "Show the translation")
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
            Eyebrow("Did you follow?")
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
                Mika(mood: .bravo, width: 140)
                    .padding(.top, 28)
                    .appearPop(delay: 0.05)
                Text("Story read!")
                    .font(.mi(30, .black))
                    .foregroundStyle(Color.miInk)
                    .padding(.top, 12)
                    .appearUp(delay: 0.15)
                Text(endMessage)
                    .font(.mi(15, .bold))
                    .foregroundStyle(Color.miMuted)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
                    .appearUp(delay: 0.2)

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
                .padding(.top, 22)
                .appearUp(delay: 0.3)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private var endMessage: String {
        let score = "\(correct) of \(story.questions.count) questions right"
        return earned > 0 ? "\(score) · +\(earned) points" : score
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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .bottom, spacing: 14) {
                    Mika(mood: .wink, width: 92)
                    VStack(alignment: .leading, spacing: 4) {
                        Eyebrow("Mika’s note")
                        Text(note.title)
                            .font(.mi(26, .black))
                            .foregroundStyle(Color.miInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.top, 28)
                .appearUp(delay: 0.05)

                HStack(spacing: 16) {
                    Text(note.glyph)
                        .font(.hanzi(44))
                        .foregroundStyle(.white)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .frame(width: 84, height: 84)
                        .background(Color.miBlue, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    VStack(alignment: .leading, spacing: 6) {
                        Text(note.pinyin)
                            .font(.mi(16, .heavy))
                            .foregroundStyle(Color.miBlue)
                        if note.glyph.unicodeScalars.contains(where: { !$0.isASCII }) {
                            SpeakButton(text: note.glyph)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .padding(.top, 20)
                .appearUp(delay: 0.12)

                VStack(alignment: .leading, spacing: 14) {
                    ForEach(note.body.indices, id: \.self) { index in
                        Text(note.body[index])
                            .font(.mi(16, .semibold))
                            .foregroundStyle(Color.miInk2)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.top, 22)
                .appearUp(delay: 0.2)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color.white)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton("Got it") {
                model.notesRead.insert(chapter.id)
                dismiss()
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 12)
            .background(Color.white)
        }
    }
}
