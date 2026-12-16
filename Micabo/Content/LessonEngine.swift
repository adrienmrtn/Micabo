import Foundation

/// One screen of a lesson.
struct LessonStep: Identifiable {
    enum Kind {
        /// Meet a new word or character, with its picture.
        case intro(Word)
        /// Meet a whole phrase, said by Mika.
        case phrase(Sentence)
        /// See a word, pick its picture.
        case picture(answer: Word, options: [Word])
        /// Hear a word or phrase, pick its meaning.
        case listen(answer: Word, options: [Word])
        /// Hear a syllable, pick its tone.
        case tone(Word)
        /// Pair words or phrases with meanings.
        case match([Word])
        /// Put the tiles in order.
        case build(Sentence, bank: [String], combine: Bool)
        /// Choose the missing word of a sentence.
        case fill(Sentence, blank: Int, options: [String])
        /// Read a question, choose the answer.
        case reply(ask: Sentence, answer: Sentence, options: [Sentence])
        /// Listen and repeat.
        case speak(Word)
        /// Trace a character.
        case trace(String)
    }

    /// What a checkpoint groups its questions by.
    enum Skill: String, CaseIterable {
        case listening = "Listening"
        case words = "Words & sentences"
        case tones = "Tones"
        case writing = "Writing"
    }

    let id: Int
    let kind: Kind
}

extension LessonStep.Kind {
    /// The learned word or phrase this step tests, if it tests exactly one.
    var subject: String? {
        switch self {
        case .picture(let answer, _), .listen(let answer, _): return answer.hanzi
        case .tone(let word): return word.hanzi
        case .build(let sentence, _, _), .fill(let sentence, _, _): return sentence.hanzi
        case .reply(_, let answer, _): return answer.hanzi
        default: return nil
        }
    }

    var skill: LessonStep.Skill {
        switch self {
        case .listen: return .listening
        case .tone: return .tones
        case .trace: return .writing
        default: return .words
        }
    }
}

/// Turns a lesson's content into its sequence of exercises.
///
/// New material always comes first, each item checked right after the next one is shown.
/// The practice that follows is rotated by the lesson's position in the course, so two
/// lessons in a row never play in the same order.
enum LessonEngine {
    static func steps(for lesson: Lesson, before: [Lesson]) -> [LessonStep] {
        let seed = before.count
        let words = lesson.words
        let sentences = lesson.sentences
        let combine = lesson.isCharacters

        let knownWords = before.flatMap { $0.words }.filter { $0.art != nil }
        let knownSentences = before.filter { !$0.isCharacters }.flatMap { $0.sentences }
        let wordPool = words + knownWords
        let phrasePool = (sentences + knownSentences).map { $0.asWord }
        let tokenPool = (sentences + knownSentences).flatMap { $0.tokens } + wordPool.map { $0.hanzi }

        func check(_ word: Word) -> LessonStep.Kind {
            let choices = options(for: word, in: wordPool)
            return word.art != nil ? .picture(answer: word, options: choices) : .listen(answer: word, options: choices)
        }

        func listen(_ sentence: Sentence) -> LessonStep.Kind {
            .listen(answer: sentence.asWord, options: options(for: sentence.asWord, in: phrasePool))
        }

        var kinds: [LessonStep.Kind] = []

        // New words, each checked once the next one has been shown.
        for (index, word) in words.enumerated() {
            kinds.append(.intro(word))
            if index >= 1 {
                kinds.append(check(words[index - 1]))
            }
        }

        // Practice on the words.
        var wordPractice: [LessonStep.Kind] = []
        var pairs = words
        if let review = knownWords.shuffled().first(where: { old in !words.contains { $0.hanzi == old.hanzi } }) {
            pairs.append(review)
        }
        if pairs.count >= 2, !words.isEmpty {
            wordPractice.append(.match(pairs))
        }
        if let toned = words.first(where: { $0.hanzi.count == 1 && (1...4).contains($0.tone) }) {
            wordPractice.append(.tone(toned))
        }
        if let last = words.last, words.count >= 2 {
            wordPractice.append(check(last))
        }
        kinds.append(contentsOf: rotated(wordPractice, by: seed))

        // One item from an earlier lesson, so nothing is seen only once.
        if let old = knownWords.shuffled().first(where: { old in !words.contains { $0.hanzi == old.hanzi } }),
           seed % 2 == 0 {
            kinds.append(.picture(answer: old, options: options(for: old, in: wordPool)))
        }

        if combine {
            for sentence in sentences where sentence.tokens.count >= 2 {
                kinds.append(.build(sentence, bank: bank(for: sentence, extras: wordPool.map { $0.hanzi }), combine: true))
            }
        } else {
            // New phrases, each checked by ear once the next one has been shown.
            for (index, sentence) in sentences.enumerated() {
                kinds.append(.phrase(sentence))
                if index >= 1 {
                    kinds.append(listen(sentences[index - 1]))
                }
            }

            var practice: [LessonStep.Kind] = []

            let buildable = rotated(sentences.filter { $0.tokens.count >= 2 }, by: seed)
            for sentence in buildable.prefix(words.isEmpty ? 2 : 1) {
                practice.append(.build(sentence, bank: bank(for: sentence, extras: tokenPool), combine: false))
            }

            let fillable = sentences.filter { $0.tokens.count >= 3 }
            if !fillable.isEmpty {
                let sentence = fillable[(seed + 1) % fillable.count]
                let blank = seed % sentence.tokens.count
                let answer = sentence.tokens[blank]
                var choices: [String] = [answer]
                for token in tokenPool.shuffled() where !choices.contains(token) && !sentence.tokens.contains(token) {
                    choices.append(token)
                    if choices.count == 3 { break }
                }
                if choices.count >= 2 {
                    practice.append(.fill(sentence, blank: blank, options: choices.shuffled()))
                }
            }

            for dialogue in lesson.dialogues ?? [] {
                guard let ask = sentences.first(where: { $0.hanzi == dialogue.ask }),
                      let answer = sentences.first(where: { $0.hanzi == dialogue.reply }) else { continue }
                var choices: [Sentence] = [answer]
                for other in (sentences + knownSentences).shuffled()
                where other.hanzi != ask.hanzi && !other.hanzi.hasSuffix("？") && !choices.contains(where: { $0.hanzi == other.hanzi }) {
                    choices.append(other)
                    if choices.count == 3 { break }
                }
                if choices.count >= 2 {
                    practice.append(.reply(ask: ask, answer: answer, options: choices.shuffled()))
                }
            }

            if words.isEmpty, sentences.count >= 2 {
                var phrasePairs = sentences.map { $0.asWord }
                if let review = knownSentences.shuffled().first(where: { old in !sentences.contains { $0.hanzi == old.hanzi } }) {
                    phrasePairs.append(review.asWord)
                }
                practice.append(.match(phrasePairs))
            }
            if let last = sentences.last, sentences.count >= 2 {
                practice.append(listen(last))
            }
            kinds.append(contentsOf: rotated(practice, by: seed))
        }

        // Say one thing out loud, then write.
        if combine || sentences.isEmpty {
            if !words.isEmpty {
                kinds.append(.speak(words[seed % words.count]))
            }
        } else {
            kinds.append(.speak(sentences[seed % sentences.count].asWord))
        }
        if !lesson.trace.isEmpty {
            kinds.append(.trace(lesson.trace))
        }

        return kinds.enumerated().map { LessonStep(id: $0.offset, kind: $0.element) }
    }

    // MARK: Review

    /// One question per item, alternating the kind of question so a session never feels flat.
    static func reviewSteps(for items: [Word], pool learned: [Word]) -> [LessonStep] {
        let store = ContentStore.shared
        let pool = learned.count >= 4 ? learned : store.lessons.flatMap { $0.items }
        let wordPool = pool.filter { $0.art != nil }
        let phrasePool = pool.filter { $0.art == nil }
        let tokenPool = pool.compactMap { store.sentence($0.hanzi) }.flatMap { $0.tokens } + wordPool.map { $0.hanzi }

        var kinds: [LessonStep.Kind] = []
        for (index, item) in items.shuffled().enumerated() {
            if let sentence = store.sentence(item.hanzi) {
                if sentence.tokens.count >= 2, index % 2 == 0 {
                    kinds.append(.build(sentence, bank: bank(for: sentence, extras: tokenPool), combine: false))
                } else {
                    kinds.append(.listen(answer: item, options: options(for: item, in: phrasePool)))
                }
            } else if item.hanzi.count == 1, (1...4).contains(item.tone), index % 3 == 0 {
                kinds.append(.tone(item))
            } else if item.art != nil, index % 2 == 0 {
                kinds.append(.picture(answer: item, options: options(for: item, in: wordPool)))
            } else {
                kinds.append(.listen(answer: item, options: options(for: item, in: item.art != nil ? wordPool : phrasePool)))
            }
        }
        return kinds.enumerated().map { LessonStep(id: $0.offset, kind: $0.element) }
    }

    // MARK: Checkpoint

    /// Tone number read from the accent of a pinyin syllable, 0 when it has none.
    static func tone(ofPinyin pinyin: String) -> Int {
        let marks: [(String, Int)] = [("āēīōūǖ", 1), ("áéíóúǘ", 2), ("ǎěǐǒǔǚ", 3), ("àèìòùǜ", 4)]
        for character in pinyin.lowercased() {
            for (letters, tone) in marks where letters.contains(character) {
                return tone
            }
        }
        return 0
    }

    /// A short test on one chapter: listening, words and sentences, tones, then writing.
    static func checkpointSteps(for chapter: Chapter) -> [LessonStep] {
        let items = chapter.lessons.flatMap { $0.items }
        let words = chapter.lessons.flatMap { $0.words }.filter { $0.art != nil }
        let sentences = chapter.lessons.filter { !$0.isCharacters }.flatMap { $0.sentences }
        let phrases = sentences.map { $0.asWord }
        let tokenPool = sentences.flatMap { $0.tokens } + words.map { $0.hanzi }
        var kinds: [LessonStep.Kind] = []

        // Listening.
        for item in items.shuffled().prefix(3) {
            let pool = item.art != nil ? words : (phrases.isEmpty ? items : phrases)
            kinds.append(.listen(answer: item, options: options(for: item, in: pool)))
        }

        // Words and sentences.
        var mixed: [LessonStep.Kind] = []
        for word in words.shuffled().prefix(2) {
            mixed.append(.picture(answer: word, options: options(for: word, in: words)))
        }
        for sentence in sentences.filter({ $0.tokens.count >= 2 }).shuffled().prefix(4 - mixed.count) {
            mixed.append(.build(sentence, bank: bank(for: sentence, extras: tokenPool), combine: false))
        }
        if mixed.count < 4 {
            for word in words.shuffled().dropFirst(2).prefix(4 - mixed.count) {
                mixed.append(.picture(answer: word, options: options(for: word, in: words)))
            }
        }
        kinds.append(contentsOf: mixed.shuffled())

        // Tones, on the characters the chapter taught to write.
        var seen: Set<String> = []
        var toned: [Word] = []
        for lesson in chapter.lessons where seen.insert(lesson.trace).inserted {
            guard let data = StrokeStore.shared.strokes(for: lesson.trace), let pinyin = data.pinyin else { continue }
            let value = tone(ofPinyin: pinyin)
            if (1...4).contains(value) {
                toned.append(Word(hanzi: lesson.trace, pinyin: pinyin, meaning: data.meaning ?? "", tone: value))
            }
        }
        for word in toned.shuffled().prefix(2) {
            kinds.append(.tone(word))
        }

        // Writing.
        if let trace = chapter.lessons.map({ $0.trace }).filter({ !$0.isEmpty }).shuffled().first {
            kinds.append(.trace(trace))
        }

        return kinds.enumerated().map { LessonStep(id: $0.offset, kind: $0.element) }
    }

    private static func rotated<Item>(_ items: [Item], by offset: Int) -> [Item] {
        guard items.count > 1 else { return items }
        let shift = offset % items.count
        return Array(items[shift...] + items[..<shift])
    }

    private static func options(for answer: Word, in pool: [Word]) -> [Word] {
        var seen: Set<String> = [answer.hanzi]
        var others: [Word] = []
        for word in pool.shuffled() where !seen.contains(word.hanzi) && word.meaning != answer.meaning {
            seen.insert(word.hanzi)
            others.append(word)
            if others.count == 3 { break }
        }
        return (others + [answer]).shuffled()
    }

    private static func bank(for sentence: Sentence, extras: [String]) -> [String] {
        var seen = Set(sentence.tokens)
        var added: [String] = []
        for token in extras.shuffled() where !seen.contains(token) {
            seen.insert(token)
            added.append(token)
            if added.count == 2 { break }
        }
        return (sentence.tokens + added).shuffled()
    }
}
