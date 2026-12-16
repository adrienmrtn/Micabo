import SwiftUI

// The extra modules a lesson draws from, two at a time, so that lessons do not all play alike.

// MARK: - Speed pairs

/// Characters and meanings mixed in one grid, paired against the clock.
struct PairsExercise: View {
    let words: [Word]
    let onResult: (LessonFeedback) -> Void

    private struct Tile: Identifiable {
        let id: String
        let key: String
        let text: String
        let isHanzi: Bool
    }

    @State private var tiles: [Tile]
    @State private var picked: String? = nil
    @State private var matched: Set<String> = []
    @State private var wrong: Set<String> = []
    @State private var misses = 0
    @State private var start = Date()
    @State private var stopped: Date? = nil

    init(words: [Word], onResult: @escaping (LessonFeedback) -> Void) {
        self.words = words
        self.onResult = onResult
        let hanzi = words.map { Tile(id: "h" + $0.hanzi, key: $0.hanzi, text: $0.hanzi, isHanzi: true) }
        let meanings = words.map { Tile(id: "m" + $0.hanzi, key: $0.hanzi, text: $0.meaning, isHanzi: false) }
        _tiles = State(initialValue: (hanzi + meanings).shuffled())
    }

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        ExercisePage(eyebrow: String(localized: "Speed pairs"), title: String(localized: "Pair them as fast as you can")) {
            VStack(alignment: .leading, spacing: 16) {
                TimelineView(.periodic(from: start, by: 1)) { context in
                    HStack(spacing: 6) {
                        Image(systemName: "stopwatch.fill")
                        Text("\(seconds(at: stopped ?? context.date)) s")
                            .monospacedDigit()
                        Spacer()
                        Text("\(matched.count) of \(words.count)")
                            .monospacedDigit()
                    }
                    .font(.mi(15, .heavy))
                    .foregroundStyle(Color.miOrange)
                    .padding(.horizontal, 14)
                    .frame(height: 40)
                    .background(Color.miOrangeSoft, in: Capsule())
                }

                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(tiles) { tile in
                        cell(tile)
                    }
                }
            }
        }
        .onAppear { start = Date() }
    }

    private func seconds(at date: Date) -> Int {
        max(0, Int(date.timeIntervalSince(start)))
    }

    private func cell(_ tile: Tile) -> some View {
        let done = matched.contains(tile.key)
        let selected = picked == tile.id
        let missed = wrong.contains(tile.id)
        let border: Color = missed ? .miRed : (selected ? .miBlue : .miLine)
        let fill: Color = missed ? .miRedSoft : (selected ? .miBlueSoft : .white)
        return Button {
            tap(tile)
        } label: {
            Text(tile.text)
                .font(tile.isHanzi ? Font.hanzi(24) : Font.mi(15, .heavy))
                .foregroundStyle(Color.miInk)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .lineLimit(2)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity)
                .frame(height: 64)
                .background(done ? Color.miGreenSoft : fill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(done ? Color.miGreen : border, lineWidth: selected || missed || done ? 3 : 2)
                }
                .opacity(done ? 0.45 : 1)
                .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.95, haptic: false))
        .disabled(done)
        .animation(.miSnappy, value: selected)
        .animation(.miSnappy, value: done)
        .animation(.miSnappy, value: missed)
    }

    private func tap(_ tile: Tile) {
        guard stopped == nil, !matched.contains(tile.key) else { return }
        if tile.isHanzi { Speaker.shared.say(tile.text) }
        guard let first = tiles.first(where: { $0.id == picked }) else {
            Haptics.selection()
            picked = tile.id
            return
        }
        if first.id == tile.id {
            picked = nil
            return
        }
        picked = nil
        if first.key == tile.key {
            Haptics.impact(.medium)
            matched.insert(tile.key)
            if matched.count == words.count { finish() }
        } else {
            Haptics.error()
            misses += 1
            wrong = [first.id, tile.id]
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                wrong = []
            }
        }
    }

    private func finish() {
        let end = Date()
        stopped = end
        let time = seconds(at: end)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            onResult(LessonFeedback(
                kind: misses <= 2 ? .correct : .almost,
                title: misses == 0 ? String(localized: "Perfect pairs!") : String(localized: "All paired!"),
                message: misses == 0
                    ? String(localized: "Paired in \(time) seconds without a single miss.")
                    : (misses == 1
                        ? String(localized: "Paired in \(time) seconds, with \(misses) miss.")
                        : String(localized: "Paired in \(time) seconds, with \(misses) misses.")),
                primary: String(localized: "Continue")
            ))
        }
    }
}

// MARK: - Take a character apart

/// Shows a character and asks which two pieces it is made of.
struct PartsExercise: View {
    let character: String
    let info: CharacterParts
    let options: [[CharacterPiece]]
    let onResult: (LessonFeedback) -> Void

    @State private var selection: Int? = nil

    private func label(_ pieces: [CharacterPiece]) -> String {
        pieces.map { $0.piece }.joined(separator: " + ")
    }

    var body: some View {
        ExercisePage(
            eyebrow: String(localized: "Inside the character"),
            title: String(localized: "Which two pieces make it?"),
            action: String(localized: "Check"),
            actionEnabled: selection != nil,
            onAction: check
        ) {
            VStack(spacing: 20) {
                HStack(spacing: 16) {
                    Text(character)
                        .font(.hanzi(64))
                        .foregroundStyle(.white)
                        .frame(width: 112, height: 112)
                        .background(Color.miBlue, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(info.pinyin)
                            .font(.mi(18, .heavy))
                            .foregroundStyle(Color.miBlue)
                        Text(info.meaning)
                            .font(.mi(16, .bold))
                            .foregroundStyle(Color.miInk2)
                        SpeakButton(text: character)
                    }
                    Spacer(minLength: 0)
                }
                .padding(14)
                .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                VStack(spacing: 10) {
                    ForEach(options.indices, id: \.self) { index in
                        optionRow(index)
                    }
                }
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                Speaker.shared.say(character)
            }
        }
    }

    private func optionRow(_ index: Int) -> some View {
        let selected = selection == index
        let pieces = options[index]
        return Button {
            Haptics.selection()
            selection = index
        } label: {
            HStack(spacing: 12) {
                ForEach(pieces.indices, id: \.self) { position in
                    if position > 0 {
                        Image(systemName: "plus")
                            .font(.system(size: 14, weight: .black))
                            .foregroundStyle(Color.miMuted)
                    }
                    Text(pieces[position].piece)
                        .font(.hanzi(28))
                        .foregroundStyle(Color.miInk)
                        .frame(width: 52, height: 52)
                        .background(Color.miFill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 72)
            .background(selected ? Color.miBlueSoft : .white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(selected ? Color.miBlue : Color.miLine, lineWidth: selected ? 3 : 2)
            }
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.98, haptic: false))
        .animation(.miSnappy, value: selected)
        .accessibilityLabel(label(pieces))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func check() {
        guard let selection, options.indices.contains(selection) else { return }
        let glossed = info.parts.map { "\($0.piece) \($0.gloss)" }.joined(separator: " + ")
        let right = label(options[selection]) == label(info.parts)
        onResult(LessonFeedback(
            kind: right ? .correct : .wrong,
            title: right ? String(localized: "Exactly!") : String(localized: "Not quite"),
            phrase: "\(character) = \(label(info.parts))",
            pinyin: glossed,
            message: info.note,
            primary: right ? String(localized: "Continue") : String(localized: "Got it")
        ))
    }
}

// MARK: - Odd one out

/// Four words, three of which belong together.
struct OddExercise: View {
    let options: [Word]
    let odd: Word
    let theme: String
    let onResult: (LessonFeedback) -> Void

    @State private var selection: String? = nil

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        ExercisePage(
            eyebrow: String(localized: "Odd one out"),
            title: String(localized: "Which one does not belong?"),
            action: String(localized: "Check"),
            actionEnabled: selection != nil,
            onAction: check
        ) {
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(options) { word in
                    tile(word)
                }
            }
        }
    }

    private func tile(_ word: Word) -> some View {
        let selected = selection == word.hanzi
        return Button {
            Haptics.selection()
            Speaker.shared.say(word.hanzi)
            selection = word.hanzi
        } label: {
            VStack(spacing: 4) {
                Text(word.hanzi)
                    .font(.hanzi(32))
                    .foregroundStyle(Color.miInk)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text(word.pinyin)
                    .font(.mi(14, .bold))
                    .foregroundStyle(Color.miMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .frame(height: 112)
            .background(selected ? Color.miBlueSoft : .white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(selected ? Color.miBlue : Color.miLine, lineWidth: selected ? 3 : 2)
            }
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.96, haptic: false))
        .animation(.miSnappy, value: selected)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func check() {
        let right = selection == odd.hanzi
        let others = options.filter { $0.hanzi != odd.hanzi }.map { $0.hanzi }.joined(separator: ", ")
        onResult(LessonFeedback(
            kind: right ? .correct : .wrong,
            title: right ? String(localized: "Spotted!") : String(localized: "Not quite"),
            phrase: odd.hanzi,
            pinyin: odd.pinyin,
            message: String(localized: "\(odd.hanzi) means “\(odd.meaning)”. The others are all \(theme): \(others)."),
            primary: right ? String(localized: "Continue") : String(localized: "Got it")
        ))
    }
}

// MARK: - Find the question

/// Shows an answer and asks which question came before it.
struct AskExercise: View {
    let reply: Sentence
    let ask: Sentence
    let options: [Sentence]
    let onResult: (LessonFeedback) -> Void

    @State private var selection: String? = nil

    var body: some View {
        ExercisePage(
            eyebrow: String(localized: "Conversation"),
            title: String(localized: "What was the question?"),
            action: String(localized: "Check"),
            actionEnabled: selection != nil,
            onAction: check
        ) {
            VStack(spacing: 14) {
                HStack {
                    Spacer(minLength: 40)
                    Text(selection ?? "？")
                        .font(.hanzi(20))
                        .foregroundStyle(selection == nil ? Color.miBlue : Color.miInk)
                        .padding(.horizontal, 16)
                        .frame(minWidth: 96, minHeight: 54)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(Color.miBlue, style: StrokeStyle(lineWidth: 2, dash: selection == nil ? [6, 5] : []))
                        }
                }

                HStack(alignment: .top, spacing: 12) {
                    Mika(mood: .happy, width: 64)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(reply.hanzi)
                            .font(.hanzi(24))
                            .foregroundStyle(Color.miInk)
                        Text(reply.pinyin)
                            .font(.mi(14, .bold))
                            .foregroundStyle(Color.miBlue)
                        Text(reply.meaning)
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
                .padding(.top, 6)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                Speaker.shared.say(reply.hanzi)
            }
        }
    }

    private func optionRow(_ option: Sentence) -> some View {
        let selected = selection == option.hanzi
        return Button {
            Haptics.selection()
            Speaker.shared.say(option.hanzi)
            withAnimation(.miSnappy) { selection = option.hanzi }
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
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func check() {
        let right = selection == ask.hanzi
        onResult(LessonFeedback(
            kind: right ? .correct : .wrong,
            title: right ? String(localized: "Correct!") : String(localized: "Not quite"),
            phrase: ask.hanzi,
            pinyin: ask.pinyin,
            message: "\(ask.meaning) \(reply.meaning)",
            primary: right ? String(localized: "Continue") : String(localized: "Got it")
        ))
    }
}

// MARK: - Lightning round

/// A run of quick true-or-false cards.
struct BlitzExercise: View {
    let items: [BlitzItem]
    let onResult: (LessonFeedback) -> Void

    @State private var index = 0
    @State private var right = 0
    /// Whether the last answer was right, while its colour shows.
    @State private var flash: Bool? = nil

    private var item: BlitzItem? {
        items.indices.contains(index) ? items[index] : nil
    }

    var body: some View {
        ExercisePage(eyebrow: String(localized: "Lightning round"), title: String(localized: "True or false?")) {
            VStack(spacing: 18) {
                HStack(spacing: 6) {
                    ForEach(items.indices, id: \.self) { position in
                        Capsule()
                            .fill(position < index ? Color.miBlue : (position == index ? Color.miBlueMid : Color.miTrack))
                            .frame(height: 6)
                    }
                }

                if let item {
                    card(item)
                        .id(index)
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .offset(x: 40)),
                            removal: .opacity
                        ))
                }

                HStack(spacing: 12) {
                    answerButton(false)
                    answerButton(true)
                }
            }
        }
        .onAppear { speak() }
    }

    private func card(_ item: BlitzItem) -> some View {
        let border: Color = flash == nil ? .miLine : (flash == true ? .miGreen : .miRed)
        let fill: Color = flash == nil ? .white : (flash == true ? .miGreenSoft : .miRedSoft)
        return VStack(spacing: 6) {
            Text(item.word.hanzi)
                .font(.hanzi(44))
                .foregroundStyle(Color.miInk)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.5)
                .lineLimit(2)
            Text(item.word.pinyin)
                .font(.mi(16, .bold))
                .foregroundStyle(Color.miBlue)
                .multilineTextAlignment(.center)
            Text("means")
                .font(.mi(13, .bold))
                .foregroundStyle(Color.miMuted)
                .padding(.top, 8)
            Text("“\(item.shown)”")
                .font(.mi(22, .black))
                .foregroundStyle(Color.miInk)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if flash == false {
                Text(item.isTrue ? "It does mean that." : "No: it means “\(item.word.meaning)”.")
                    .font(.mi(14, .bold))
                    .foregroundStyle(Color.miRedDeep)
                    .multilineTextAlignment(.center)
                    .padding(.top, 6)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 26)
        .frame(maxWidth: .infinity, minHeight: 250)
        .background(fill, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(border, lineWidth: flash == nil ? 2 : 3)
        }
    }

    private func answerButton(_ value: Bool) -> some View {
        Button {
            answer(value)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: value ? "checkmark" : "xmark")
                    .font(.system(size: 18, weight: .black))
                Text(value ? "True" : "False")
                    .font(.mi(17, .black))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(value ? Color.miGreen : Color.miRed, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.95, haptic: false))
        .disabled(flash != nil)
    }

    private func speak() {
        if let item { Speaker.shared.say(item.word.hanzi) }
    }

    private func answer(_ value: Bool) {
        guard flash == nil, let item else { return }
        let good = value == item.isTrue
        if good {
            right += 1
            Haptics.impact(.medium)
        } else {
            Haptics.error()
        }
        withAnimation(.miSnappy) { flash = good }
        DispatchQueue.main.asyncAfter(deadline: .now() + (good ? 0.5 : 1.4)) {
            if index + 1 < items.count {
                withAnimation(.miSmooth) {
                    index += 1
                    flash = nil
                }
                speak()
            } else {
                finish()
            }
        }
    }

    private func finish() {
        let missed = items.count - right
        onResult(LessonFeedback(
            kind: missed <= 1 ? .correct : .wrong,
            title: missed == 0 ? String(localized: "Lightning fast!") : (missed == 1 ? String(localized: "Nearly perfect!") : String(localized: "A bit too fast")),
            message: String(localized: "\(right) of \(items.count) right."),
            primary: missed <= 1 ? String(localized: "Continue") : String(localized: "Got it")
        ))
    }
}
