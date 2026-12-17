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

/// The outcome of one graded exercise.
struct StepResult {
    let skill: LessonStep.Skill
    let correct: Bool
}

/// Plays a run of exercises one after the other, then the matching end screen:
/// a lesson, a review session or a chapter checkpoint.
struct LessonFlowView: View {
    enum Mode {
        case lesson(Lesson)
        case review
        case checkpoint(Chapter)
    }

    let mode: Mode

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var model: AppModel
    @State private var steps: [LessonStep]
    @State private var index = 0
    @State private var feedback: LessonFeedback?
    @State private var mistakes = 0
    @State private var finished = false
    @State private var confirmQuit = false
    @State private var outOfHearts = false
    /// A step was answered but not yet left, because the hearts ran out on it.
    @State private var pendingAdvance = false
    @State private var results: [StepResult] = []

    /// Lessons and checkpoints cost a heart per mistake. Reviews never do: they win one back.
    private var usesHearts: Bool {
        if case .review = mode { return false }
        return true
    }

    init(lesson: Lesson) {
        mode = .lesson(lesson)
        _steps = State(initialValue: LessonEngine.steps(for: lesson, before: ContentStore.shared.lessonsBefore(lesson)))
    }

    /// A review session on these items; `learned` supplies the wrong answers.
    init(review items: [Word], learned: [Word]) {
        mode = .review
        _steps = State(initialValue: LessonEngine.reviewSteps(for: items, pool: learned))
    }

    init(checkpoint chapter: Chapter) {
        mode = .checkpoint(chapter)
        _steps = State(initialValue: LessonEngine.checkpointSteps(for: chapter))
    }

    private var correctCount: Int {
        results.filter { $0.correct }.count
    }

    private var sessionName: String {
        switch mode {
        case .lesson: return String(localized: "this lesson")
        case .review: return String(localized: "this review")
        case .checkpoint: return String(localized: "this checkpoint")
        }
    }

    private var progress: Double {
        steps.isEmpty ? 0 : Double(index) / Double(steps.count)
    }

    private var earned: Int {
        max(10, 20 - mistakes * 2)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.white.ignoresSafeArea()

            if finished || steps.isEmpty {
                endScreen
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else {
                VStack(spacing: 0) {
                    header
                    ZStack {
                        exercise(steps[index])
                            .id(index)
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
                FeedbackPanel(feedback: feedback, onPrimary: continueTapped, onSecondary: continueTapped)
                    .transition(.move(edge: .bottom))
                    .zIndex(1)
            }
        }
        .confirmationDialog("Quit \(sessionName)?", isPresented: $confirmQuit, titleVisibility: .visible) {
            Button("Quit \(sessionName)", role: .destructive) { dismiss() }
            Button("Keep learning", role: .cancel) {}
        } message: {
            Text("You’ll lose your progress in \(sessionName).")
        }
        .interactiveDismissDisabled()
        .fullScreenCover(isPresented: $outOfHearts) {
            HeartsView(blocking: true, onClose: { dismiss() }, onUnlocked: {
                outOfHearts = false
                if feedback == nil, !finished, !steps.isEmpty, pendingAdvance {
                    pendingAdvance = false
                    advance()
                }
            })
        }
        .onAppear {
            model.refreshHearts()
            if usesHearts, !model.hasHearts, !steps.isEmpty { outOfHearts = true }
        }
    }

    @ViewBuilder
    private var endScreen: some View {
        switch mode {
        case .lesson(let lesson):
            LessonCompleteView(lesson: lesson, earned: earned, correct: correctCount, total: results.count) { dismiss() }
        case .review:
            ReviewCompleteView(correct: correctCount, total: results.count) { dismiss() }
        case .checkpoint(let chapter):
            CheckpointView(chapter: chapter, results: results) { dismiss() }
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            IconButton(systemName: "xmark", iconSize: 18, label: String(localized: "Close lesson")) {
                confirmQuit = true
            }
            ProgressBar(value: progress)
            Text("\(index + 1)/\(steps.count)")
                .font(.mi(13, .heavy))
                .foregroundStyle(Color.miMuted)
                .monospacedDigit()
                .frame(minWidth: 44)
                .contentTransition(.numericText())
            if usesHearts {
                HeartsBadge(count: model.hearts, unlimited: model.isPremium)
                    .padding(.trailing, 4)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 48)
    }

    @ViewBuilder
    private func exercise(_ step: LessonStep) -> some View {
        switch step.kind {
        case .intro(let word):
            IntroExercise(word: word, onContinue: advance)
        case .phrase(let sentence):
            PhraseExercise(sentence: sentence, onContinue: advance)
        case .picture(let answer, let options):
            PictureExercise(answer: answer, options: options, onResult: show)
        case .listen(let answer, let options):
            ListenExercise(answer: answer, options: options, onResult: show)
        case .match(let words):
            MatchExercise(words: words, onResult: show)
        case .build(let sentence, let bank, let combine):
            BuildExercise(sentence: sentence, bank: bank, combine: combine, onResult: show)
        case .tone(let word):
            ToneExercise(word: word, onResult: show)
        case .fill(let sentence, let blank, let options):
            FillExercise(sentence: sentence, blank: blank, options: options, onResult: show)
        case .reply(let ask, let answer, let options):
            ReplyExercise(ask: ask, answer: answer, options: options, onResult: show)
        case .pairs(let words):
            PairsExercise(words: words, onResult: show)
        case .parts(let character, let info, let options):
            PartsExercise(character: character, info: info, options: options, onResult: show)
        case .odd(let options, let odd, let theme):
            OddExercise(options: options, odd: odd, theme: theme, onResult: show)
        case .ask(let reply, let ask, let options):
            AskExercise(reply: reply, ask: ask, options: options, onResult: show)
        case .blitz(let items):
            BlitzExercise(items: items, onResult: show)
        case .speak(let word):
            SpeakExercise(word: word, onContinue: advance)
        case .trace(let character):
            TraceExercise(character: character, onResult: show)
        }
    }

    private func show(_ result: LessonFeedback) {
        switch result.kind {
        case .correct:
            Haptics.success()
        case .almost:
            Haptics.warning()
        case .wrong:
            Haptics.error()
            mistakes += 1
            if usesHearts { model.loseHeart() }
        }
        if steps.indices.contains(index) {
            let kind = steps[index].kind
            let correct = result.kind == .correct
            results.append(StepResult(skill: kind.skill, correct: correct))
            if let subject = kind.subject {
                model.record(subject, correct: correct)
            }
            model.recordActivity()
        }
        withAnimation(.miSmooth) { feedback = result }
    }

    private func continueTapped() {
        withAnimation(.miSmooth) { feedback = nil }
        // Out of hearts with more steps to go: the lesson waits. The last step always counts.
        if usesHearts, !model.hasHearts, index + 1 < steps.count {
            pendingAdvance = true
            outOfHearts = true
            return
        }
        advance()
    }

    private func advance() {
        if index + 1 < steps.count {
            withAnimation(.miSmooth) { index += 1 }
        } else {
            Haptics.success()
            switch mode {
            case .lesson(let lesson):
                model.complete(lesson, points: earned)
            case .review:
                model.gems += correctCount
                model.earnHeart()
            case .checkpoint(let chapter):
                let score = results.isEmpty ? 0 : correctCount * 100 / results.count
                model.checkpoints[chapter.id] = max(model.checkpoints[chapter.id] ?? 0, score)
                if score >= CheckpointView.passMark { model.gems += 10 }
            }
            withAnimation(.miSmooth) { finished = true }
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

struct ExercisePage<Content: View>: View {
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

// MARK: - Meet a word

private struct IntroExercise: View {
    let word: Word
    let onContinue: () -> Void

    var body: some View {
        ExercisePage(
            eyebrow: word.hanzi.count == 1 ? String(localized: "New character") : String(localized: "New word"),
            title: word.hint == nil ? String(localized: "Meet a new word") : String(localized: "Here is how to remember it"),
            action: String(localized: "Got it"),
            onAction: onContinue
        ) {
            VStack(spacing: 6) {
                WordArt(word: word, size: 150)
                    .padding(.bottom, 4)
                    .appearPop()
                Text(word.hanzi)
                    .font(.hanzi(word.hanzi.count > 2 ? 64 : 88))
                    .foregroundStyle(Color.miInk)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .appearPop(delay: 0.05)
                Text(word.pinyin)
                    .font(.mi(26, .black))
                    .foregroundStyle(Color.miBlue)
                Text(word.meaning)
                    .font(.mi(17, .bold))
                    .foregroundStyle(Color.miInk2)
                if let hint = word.hint {
                    Text(hint)
                        .font(.mi(15, .semibold))
                        .foregroundStyle(Color.miInk2)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity)
                        .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .padding(.top, 10)
                }
                SpeakButton(text: word.hanzi, size: 52, background: .miBlue, foreground: .white)
                    .padding(.top, 14)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)
            .padding(.horizontal, 18)
            .cardBorder(radius: 24, lineWidth: 2)
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                Speaker.shared.say(word.hanzi)
            }
        }
    }
}

// MARK: - Meet a phrase

/// A whole phrase, said by Mika: the natural meaning first, the word-by-word reading under it.
private struct PhraseExercise: View {
    let sentence: Sentence
    let onContinue: () -> Void

    var body: some View {
        ExercisePage(eyebrow: String(localized: "New phrase"), title: String(localized: "Mika says…"), action: String(localized: "Got it"), onAction: onContinue) {
            VStack(spacing: 14) {
                Mika(mood: .happy, width: 96)
                    .appearPop()
                VStack(spacing: 6) {
                    Text(sentence.hanzi)
                        .font(.hanzi(40))
                        .foregroundStyle(Color.miInk)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                    Text(sentence.pinyin)
                        .font(.mi(20, .black))
                        .foregroundStyle(Color.miBlue)
                        .multilineTextAlignment(.center)
                    Text(sentence.meaning)
                        .font(.mi(20, .heavy))
                        .foregroundStyle(Color.miInk)
                        .multilineTextAlignment(.center)
                        .padding(.top, 6)
                    if let literal = sentence.literal {
                        Text("Word by word: \(literal)")
                            .font(.mi(14, .semibold))
                            .foregroundStyle(Color.miMuted)
                            .multilineTextAlignment(.center)
                    }
                    SpeakButton(text: sentence.hanzi, size: 52, background: .miBlue, foreground: .white)
                        .padding(.top, 12)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .padding(.horizontal, 16)
                .cardBorder(radius: 24, lineWidth: 2)
            }
            .frame(maxWidth: .infinity)
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                Speaker.shared.say(sentence.hanzi)
            }
        }
    }
}

// MARK: - Pick the picture

private struct PictureExercise: View {
    let answer: Word
    let options: [Word]
    let onResult: (LessonFeedback) -> Void

    @State private var selection: String? = nil

    var body: some View {
        ExercisePage(
            eyebrow: String(localized: "Pictures"),
            title: String(localized: "Which picture is it?"),
            action: String(localized: "Check"),
            actionEnabled: selection != nil,
            onAction: check
        ) {
            VStack(spacing: 20) {
                HStack(spacing: 14) {
                    Text(answer.hanzi)
                        .font(.hanzi(72))
                        .foregroundStyle(Color.miInk)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(answer.pinyin)
                            .font(.mi(22, .black))
                            .foregroundStyle(Color.miBlue)
                        SpeakButton(text: answer.hanzi, size: 40, background: .miBlue, foreground: .white)
                    }
                }
                .frame(maxWidth: .infinity)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(options) { option in
                        tile(option)
                    }
                }
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                Speaker.shared.say(answer.hanzi)
            }
        }
    }

    private func tile(_ option: Word) -> some View {
        let selected = selection == option.hanzi
        return Button {
            Haptics.selection()
            selection = option.hanzi
        } label: {
            VStack(spacing: 4) {
                WordArt(word: option, size: 96)
                Text(option.meaning)
                    .font(.mi(15, .heavy))
                    .foregroundStyle(Color.miInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(selected ? Color.miBlueSoft : .white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(selected ? Color.miBlue : Color.miLine, lineWidth: selected ? 3 : 2)
            }
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.97, haptic: false))
        .animation(.miSnappy, value: selected)
        .accessibilityLabel(option.meaning)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func check() {
        if selection == answer.hanzi {
            onResult(LessonFeedback(kind: .correct, title: String(localized: "Correct!"), phrase: answer.hanzi, pinyin: answer.pinyin, message: answer.meaning, primary: String(localized: "Continue")))
        } else {
            let hint = answer.hint ?? String(localized: "You’ll see it again.")
            onResult(LessonFeedback(kind: .wrong, title: String(localized: "Not quite"), phrase: answer.hanzi, pinyin: answer.pinyin, message: String(localized: "It means “\(answer.meaning)”. \(hint)"), primary: String(localized: "Got it")))
        }
    }
}

// MARK: - Listen and choose

private struct ListenExercise: View {
    let answer: Word
    let options: [Word]
    let onResult: (LessonFeedback) -> Void

    @State private var selection: String? = nil
    @State private var plays = 0

    var body: some View {
        ExercisePage(
            eyebrow: String(localized: "Listening"),
            title: String(localized: "Tap what you hear"),
            action: String(localized: "Check"),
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

                VStack(spacing: 10) {
                    ForEach(options) { option in
                        optionRow(option)
                    }
                }
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { play(slow: false) }
        }
    }

    private func optionRow(_ option: Word) -> some View {
        let selected = selection == option.hanzi
        return Button {
            Haptics.selection()
            selection = option.hanzi
        } label: {
            HStack(spacing: 12) {
                WordArt(word: option, size: 42)
                Text(option.meaning)
                    .font(.mi(17, .heavy))
                    .foregroundStyle(Color.miInk)
            }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .frame(minHeight: 62)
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

    private func play(slow: Bool) {
        plays += 1
        Speaker.shared.say(answer.hanzi, slow: slow)
    }

    private func check() {
        if selection == answer.hanzi {
            onResult(LessonFeedback(kind: .correct, title: String(localized: "Correct!"), phrase: answer.hanzi, pinyin: answer.pinyin, message: answer.meaning, primary: String(localized: "Continue")))
        } else {
            onResult(LessonFeedback(kind: .wrong, title: String(localized: "Not quite"), phrase: answer.hanzi, pinyin: answer.pinyin, message: String(localized: "It means “\(answer.meaning)”. You’ll see it again."), primary: String(localized: "Got it")))
        }
    }
}

// MARK: - Match the pairs

private struct MatchExercise: View {
    let words: [Word]
    let onResult: (LessonFeedback) -> Void

    @State private var meanings: [Word]
    @State private var left: String? = nil
    @State private var right: String? = nil
    @State private var matched: Set<String> = []
    @State private var misses = 0
    @State private var shakes = 0

    init(words: [Word], onResult: @escaping (LessonFeedback) -> Void) {
        self.words = words
        self.onResult = onResult
        _meanings = State(initialValue: words.shuffled())
    }

    var body: some View {
        ExercisePage(eyebrow: String(localized: "Match"), title: String(localized: "Pair each word with its meaning")) {
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 10) {
                    ForEach(words) { word in
                        cell(word.hanzi, key: word.hanzi, selected: left == word.hanzi, hanzi: true) {
                            Speaker.shared.say(word.hanzi)
                            left = word.hanzi
                            resolve()
                        }
                    }
                }
                VStack(spacing: 10) {
                    ForEach(meanings) { word in
                        cell(word.meaning, key: word.hanzi, selected: right == word.hanzi, hanzi: false) {
                            right = word.hanzi
                            resolve()
                        }
                    }
                }
            }
            .shake(trigger: shakes)
        }
    }

    private func cell(_ text: String, key: String, selected: Bool, hanzi: Bool, action: @escaping () -> Void) -> some View {
        let done = matched.contains(key)
        return Button {
            Haptics.selection()
            action()
        } label: {
            Text(text)
                .font(hanzi ? .hanzi(22) : .mi(15, .heavy))
                .foregroundStyle(done ? Color.miGreenDeep : Color.miInk)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.7)
                .lineLimit(2)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 8)
                .frame(height: 64)
                .background(
                    done ? Color.miGreenSoft : (selected ? Color.miBlueSoft : Color.white),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(done ? Color.miGreen : (selected ? Color.miBlue : Color.miLine), lineWidth: selected || done ? 3 : 2)
                }
                .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.97, haptic: false))
        .disabled(done)
        .animation(.miSnappy, value: selected)
        .animation(.miSnappy, value: done)
    }

    private func resolve() {
        guard let first = left, let second = right else { return }
        if first == second {
            Haptics.impact(.medium)
            matched.insert(first)
            left = nil
            right = nil
            if matched.count == words.count {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    onResult(LessonFeedback(
                        kind: .correct,
                        title: misses == 0 ? String(localized: "All matched!") : String(localized: "Matched!"),
                        message: misses == 0 ? String(localized: "No mistakes. Nicely done.") : String(localized: "You got there. These words will come back in Review."),
                        primary: String(localized: "Continue")
                    ))
                }
            }
        } else {
            Haptics.error()
            misses += 1
            withAnimation(.linear(duration: 0.4)) { shakes += 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                left = nil
                right = nil
            }
        }
    }
}

// MARK: - Build the sentence

private struct BuildExercise: View {
    let sentence: Sentence
    let bank: [String]
    var combine = false
    let onResult: (LessonFeedback) -> Void

    @State private var chosen: [Int] = []
    @Namespace private var tiles

    var body: some View {
        ExercisePage(
            eyebrow: combine ? String(localized: "Combine") : String(localized: "Build the phrase"),
            title: combine ? String(localized: "Two characters make a word") : String(localized: "Say it in Chinese"),
            action: String(localized: "Check"),
            actionEnabled: !chosen.isEmpty,
            onAction: check
        ) {
            VStack(alignment: .leading, spacing: 22) {
                HStack(spacing: 12) {
                    SpeakButton(text: sentence.hanzi, size: 40, background: .miBlue, foreground: .white)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(sentence.meaning)
                            .font(.mi(18, .heavy))
                            .foregroundStyle(Color.miInk)
                            .fixedSize(horizontal: false, vertical: true)
                        if let literal = sentence.literal {
                            Text(literal)
                                .font(.mi(14, .bold))
                                .foregroundStyle(Color.miBlue)
                        }
                    }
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
                            tileLabel(index)
                                .hidden()
                                .background(Color.miFill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        } else {
                            tile(index, placed: false)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func isLatin(_ text: String) -> Bool {
        text.unicodeScalars.allSatisfy { $0.isASCII }
    }

    private func tileLabel(_ index: Int) -> some View {
        Text(bank[index])
            .font(isLatin(bank[index]) ? .mi(18, .heavy) : .hanzi(22))
            .foregroundStyle(Color.miInk)
            .padding(.horizontal, 14)
            .frame(minWidth: 52)
            .frame(height: 48)
    }

    private func tile(_ index: Int, placed: Bool) -> some View {
        Button {
            Haptics.impact(.light)
            if !isLatin(bank[index]) { Speaker.shared.say(bank[index]) }
            withAnimation(.miSnappy) {
                if placed {
                    chosen.removeAll { $0 == index }
                } else {
                    chosen.append(index)
                }
            }
        } label: {
            tileLabel(index)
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
        if built == sentence.tokens.joined() {
            onResult(LessonFeedback(
                kind: .correct,
                title: String(localized: "Correct!"),
                phrase: sentence.hanzi,
                pinyin: sentence.pinyin,
                message: sentence.meaning,
                primary: String(localized: "Continue")
            ))
        } else {
            let literal = sentence.tokens.joined(separator: " · ")
            onResult(LessonFeedback(
                kind: .wrong,
                title: String(localized: "Not quite"),
                phrase: sentence.hanzi,
                pinyin: sentence.pinyin,
                message: String(localized: "Word by word: \(literal)"),
                primary: String(localized: "Got it")
            ))
        }
    }
}

// MARK: - Pick the tone

private struct ToneExercise: View {
    let word: Word
    let onResult: (LessonFeedback) -> Void

    @State private var selection: Int? = nil
    @State private var plays = 0

    private let names = [String(localized: "High and flat"), String(localized: "Rising"), String(localized: "Dips, then rises"), String(localized: "Falling")]

    var body: some View {
        ExercisePage(
            eyebrow: String(localized: "Tones"),
            title: String(localized: "Which tone do you hear?"),
            action: String(localized: "Check"),
            actionEnabled: selection != nil,
            onAction: check
        ) {
            VStack(spacing: 22) {
                HStack(spacing: 16) {
                    Text(word.hanzi)
                        .font(.hanzi(64))
                        .foregroundStyle(Color.miInk)
                    Button {
                        play()
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundStyle(.white)
                            .symbolEffect(.bounce, value: plays)
                            .frame(width: 72, height: 72)
                            .background(Color.miBlue, in: Circle())
                    }
                    .buttonStyle(PressableStyle(scale: 0.93))
                    .accessibilityLabel("Play audio")
                }
                .frame(maxWidth: .infinity)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(1...4, id: \.self) { tone in
                        toneTile(tone)
                    }
                }
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { play() }
        }
    }

    private func toneTile(_ tone: Int) -> some View {
        let selected = selection == tone
        return Button {
            Haptics.selection()
            selection = tone
        } label: {
            VStack(spacing: 8) {
                ToneContour(tone: tone)
                    .stroke(Color.miBlue, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                    .frame(width: 84, height: 34)
                Text(names[tone - 1])
                    .font(.mi(14, .heavy))
                    .foregroundStyle(Color.miInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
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
        .accessibilityLabel("Tone \(tone), \(names[tone - 1])")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func play() {
        plays += 1
        Speaker.shared.say(word.hanzi, slow: plays % 2 == 0)
    }

    private func check() {
        let name = names[word.tone - 1].lowercased()
        if selection == word.tone {
            onResult(LessonFeedback(kind: .correct, title: String(localized: "Correct!"), phrase: word.hanzi, pinyin: word.pinyin, message: String(localized: "Tone \(word.tone): \(name)."), primary: String(localized: "Continue")))
        } else {
            onResult(LessonFeedback(kind: .wrong, title: String(localized: "Not quite"), phrase: word.hanzi, pinyin: word.pinyin, message: String(localized: "It is tone \(word.tone): \(name)."), primary: String(localized: "Got it")))
        }
    }
}

// MARK: - Fill the gap

private struct FillExercise: View {
    let sentence: Sentence
    let blank: Int
    let options: [String]
    let onResult: (LessonFeedback) -> Void

    @State private var selection: String? = nil

    var body: some View {
        ExercisePage(
            eyebrow: String(localized: "Complete"),
            title: String(localized: "Choose the missing word"),
            action: String(localized: "Check"),
            actionEnabled: selection != nil,
            onAction: check
        ) {
            VStack(alignment: .leading, spacing: 24) {
                Text(sentence.meaning)
                    .font(.mi(18, .heavy))
                    .foregroundStyle(Color.miInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                FlowLayout(spacing: 8) {
                    ForEach(sentence.tokens.indices, id: \.self) { index in
                        if index == blank {
                            Text(selection ?? "　")
                                .font(.hanzi(26))
                                .foregroundStyle(Color.miBlue)
                                .padding(.horizontal, 12)
                                .frame(minWidth: 64)
                                .frame(height: 54)
                                .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(Color.miBlue, style: StrokeStyle(lineWidth: 2, dash: selection == nil ? [6, 5] : []))
                                }
                        } else {
                            Text(sentence.tokens[index])
                                .font(.hanzi(26))
                                .foregroundStyle(Color.miInk)
                                .frame(height: 54)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 10) {
                    ForEach(options, id: \.self) { option in
                        optionTile(option)
                    }
                }
            }
        }
    }

    private func optionTile(_ option: String) -> some View {
        let selected = selection == option
        return Button {
            Haptics.selection()
            if !option.unicodeScalars.allSatisfy({ $0.isASCII }) { Speaker.shared.say(option) }
            withAnimation(.miSnappy) { selection = option }
        } label: {
            Text(option)
                .font(.hanzi(22))
                .foregroundStyle(Color.miInk)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .frame(height: 58)
                .background(selected ? Color.miBlueSoft : .white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(selected ? Color.miBlue : Color.miLine, lineWidth: selected ? 3 : 2)
                }
                .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.96, haptic: false))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func check() {
        if selection == sentence.tokens[blank] {
            onResult(LessonFeedback(kind: .correct, title: String(localized: "Correct!"), phrase: sentence.hanzi, pinyin: sentence.pinyin, message: sentence.meaning, primary: String(localized: "Continue")))
        } else {
            onResult(LessonFeedback(kind: .wrong, title: String(localized: "Not quite"), phrase: sentence.hanzi, pinyin: sentence.pinyin, message: String(localized: "The missing word was \(sentence.tokens[blank])."), primary: String(localized: "Got it")))
        }
    }
}

// MARK: - Answer the question

private struct ReplyExercise: View {
    let ask: Sentence
    let answer: Sentence
    let options: [Sentence]
    let onResult: (LessonFeedback) -> Void

    @State private var selection: String? = nil

    var body: some View {
        ExercisePage(
            eyebrow: String(localized: "Conversation"),
            title: String(localized: "What do you answer?"),
            action: String(localized: "Check"),
            actionEnabled: selection != nil,
            onAction: check
        ) {
            VStack(spacing: 20) {
                HStack(alignment: .top, spacing: 12) {
                    Mika(mood: .happy, width: 64)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(ask.hanzi)
                            .font(.hanzi(24))
                            .foregroundStyle(Color.miInk)
                        Text(ask.pinyin)
                            .font(.mi(14, .bold))
                            .foregroundStyle(Color.miBlue)
                        Text(ask.meaning)
                            .font(.mi(14, .semibold))
                            .foregroundStyle(Color.miMuted)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                VStack(spacing: 10) {
                    ForEach(options, id: \.hanzi) { option in
                        optionRow(option)
                    }
                }
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                Speaker.shared.say(ask.hanzi)
            }
        }
    }

    private func optionRow(_ option: Sentence) -> some View {
        let selected = selection == option.hanzi
        return Button {
            Haptics.selection()
            Speaker.shared.say(option.hanzi)
            selection = option.hanzi
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(option.hanzi)
                    .font(.hanzi(20))
                    .foregroundStyle(Color.miInk)
                Text(option.pinyin)
                    .font(.mi(13, .bold))
                    .foregroundStyle(Color.miMuted)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 62)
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

    private func check() {
        if selection == answer.hanzi {
            onResult(LessonFeedback(kind: .correct, title: String(localized: "Correct!"), phrase: answer.hanzi, pinyin: answer.pinyin, message: answer.meaning, primary: String(localized: "Continue")))
        } else {
            onResult(LessonFeedback(kind: .wrong, title: String(localized: "Not quite"), phrase: answer.hanzi, pinyin: answer.pinyin, message: String(localized: "A good answer: “\(answer.meaning)”"), primary: String(localized: "Got it")))
        }
    }
}

// MARK: - Listen and repeat

/// No microphone yet: the learner listens, repeats out loud and moves on. Nothing is graded.
private struct SpeakExercise: View {
    let word: Word
    let onContinue: () -> Void

    @State private var plays = 0
    @State private var drawn = false

    private var caption: String {
        word.tone == 0 ? word.meaning : "\(word.meaning) · \(toneName)"
    }

    private var toneName: String {
        switch word.tone {
        case 1: return String(localized: "1st tone · high and flat")
        case 2: return String(localized: "2nd tone · rising")
        case 3: return String(localized: "3rd tone · dips, then rises")
        case 4: return String(localized: "4th tone · falling")
        default: return String(localized: "neutral tone · light and short")
        }
    }

    var body: some View {
        ExercisePage(
            eyebrow: String(localized: "Speaking"),
            title: String(localized: "Listen, then say it out loud"),
            action: String(localized: "I said it"),
            actionEnabled: plays > 0,
            onAction: onContinue
        ) {
            VStack(spacing: 28) {
                VStack(spacing: 4) {
                    Text(word.hanzi)
                        .font(.hanzi(word.hanzi.count > 2 ? 52 : 72))
                        .foregroundStyle(Color.miInk)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                    Text(word.pinyin)
                        .font(.mi(24, .black))
                        .foregroundStyle(Color.miInk)
                    Text(caption)
                        .font(.mi(14, .bold))
                        .foregroundStyle(Color.miMuted)
                        .multilineTextAlignment(.center)
                    if (1...4).contains(word.tone) {
                        ToneContour(tone: word.tone)
                            .trim(from: 0, to: drawn ? 1 : 0)
                            .stroke(Color.miBlue, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
                            .frame(width: 128, height: 52)
                            .padding(.top, 12)
                            .accessibilityHidden(true)
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity)
                .cardBorder(radius: 24, lineWidth: 2)

                VStack(spacing: 10) {
                    Button {
                        play()
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 30, weight: .semibold))
                            .foregroundStyle(.white)
                            .symbolEffect(.bounce, value: plays)
                            .frame(width: 80, height: 80)
                            .background(Color.miBlue, in: Circle())
                    }
                    .buttonStyle(PressableStyle(scale: 0.92))
                    .accessibilityLabel("Play \(word.pinyin)")

                    Text(plays == 0 ? "Tap to listen" : "Now say it, then tap again to compare")
                        .font(.mi(13, .heavy))
                        .foregroundStyle(Color.miMuted)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8).delay(0.3)) { drawn = true }
        }
    }

    private func play() {
        plays += 1
        Speaker.shared.say(word.hanzi, slow: plays % 2 == 0)
    }
}

// MARK: - Trace a character

private struct TraceExercise: View {
    let character: String
    let onResult: (LessonFeedback) -> Void

    @State private var strokes: [[CGPoint]] = []
    @State private var demo = 0
    @State private var misses = 0

    private var expected: Int {
        StrokeStore.shared.strokes(for: character)?.count ?? 1
    }

    var body: some View {
        ExercisePage(
            eyebrow: String(localized: "Writing"),
            title: String(localized: "Trace \(character)"),
            action: String(localized: "Done"),
            actionEnabled: strokes.count >= expected,
            onAction: finish
        ) {
            VStack(spacing: 14) {
                Text("\(expected) strokes · \(min(strokes.count, expected)) drawn")
                    .font(.mi(14, .bold))
                    .foregroundStyle(Color.miMuted)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.miSnappy, value: strokes.count)
                TraceBoard(character: character, strokes: $strokes, demoTrigger: demo) {
                    misses += 1
                }
                .frame(maxWidth: 300)
                HStack(spacing: 10) {
                    Button {
                        Haptics.tap()
                        demo += 1
                    } label: {
                        Label("Show me", systemImage: "play.fill")
                            .font(.mi(14, .black))
                            .foregroundStyle(Color.miBlue)
                            .padding(.horizontal, 16)
                            .frame(height: 44)
                            .background(Color.miBlueSoft, in: Capsule())
                    }
                    .buttonStyle(PressableStyle(scale: 0.95, haptic: false))
                    Button {
                        Haptics.tap()
                        strokes = []
                    } label: {
                        Label("Clear", systemImage: "arrow.counterclockwise")
                            .font(.mi(14, .black))
                            .foregroundStyle(Color.miMuted)
                            .padding(.horizontal, 16)
                            .frame(height: 44)
                            .background(Color.miFill, in: Capsule())
                    }
                    .buttonStyle(PressableStyle(scale: 0.95, haptic: false))
                    .disabled(strokes.isEmpty)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { demo += 1 }
        }
    }

    private func finish() {
        // A few slips are fine; many means the stroke order is not there yet.
        let clean = misses <= max(2, expected / 2)
        onResult(LessonFeedback(
            kind: clean ? .correct : .almost,
            title: clean ? String(localized: "Nicely traced!") : String(localized: "You got there"),
            message: clean
                ? String(localized: "\(character) has \(expected) strokes. Stroke order makes characters easier to remember.")
                : String(localized: "\(misses) strokes were off. Tap “Show me” next time to watch the order first."),
            primary: String(localized: "Continue")
        ))
    }
}
