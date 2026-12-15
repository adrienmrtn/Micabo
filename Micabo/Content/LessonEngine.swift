import Foundation

/// One screen of a lesson.
struct LessonStep: Identifiable {
    enum Kind {
        /// Meet a new character, with the picture it comes from.
        case intro(Word)
        /// Meet a whole phrase, said by Mika.
        case phrase(Sentence)
        /// See a character, pick its picture.
        case picture(answer: Word, options: [Word])
        /// Hear a word or phrase, pick its meaning.
        case listen(answer: Word, options: [Word])
        /// Pair characters or phrases with meanings.
        case match([Word])
        /// Put the tiles in order.
        case build(Sentence, bank: [String], combine: Bool)
        /// Listen and repeat.
        case speak(Word)
        /// Trace a character.
        case trace(String)
    }

    let id: Int
    let kind: Kind
}

/// Turns a lesson's content into its sequence of exercises.
/// The order is always the same; only the wrong answers and the tile order are shuffled.
enum LessonEngine {
    static func steps(for lesson: Lesson, before: [Lesson]) -> [LessonStep] {
        let kinds = lesson.isCharacters
            ? characterSteps(lesson, before: before)
            : phraseSteps(lesson, before: before)
        return kinds.enumerated().map { LessonStep(id: $0.offset, kind: $0.element) }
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

    // MARK: Characters

    private static func characterSteps(_ lesson: Lesson, before: [Lesson]) -> [LessonStep.Kind] {
        let words = lesson.words
        let known = before.filter { $0.isCharacters }.flatMap { $0.words }
        let pool = words + known
        var kinds: [LessonStep.Kind] = []

        func picture(_ word: Word) -> LessonStep.Kind {
            .picture(answer: word, options: options(for: word, in: pool))
        }

        for word in words.prefix(2) {
            kinds.append(.intro(word))
        }
        if let first = words.first {
            kinds.append(picture(first))
        }
        for (index, word) in words.enumerated().dropFirst(2) {
            kinds.append(.intro(word))
            kinds.append(picture(words[index - 1]))
            kinds.append(.listen(answer: word, options: options(for: word, in: pool)))
        }

        var pairs = words
        if let review = known.shuffled().first {
            pairs.append(review)
        }
        if pairs.count >= 2 {
            kinds.append(.match(pairs))
        }

        for sentence in lesson.sentences where sentence.tokens.count >= 2 {
            kinds.append(.build(sentence, bank: bank(for: sentence, extras: pool.map { $0.hanzi }), combine: true))
        }
        if let last = words.last, words.count >= 2 {
            kinds.append(picture(last))
        }
        if let first = words.first {
            kinds.append(.speak(first))
        }
        if !lesson.trace.isEmpty {
            kinds.append(.trace(lesson.trace))
        }
        return kinds
    }

    // MARK: Phrases

    private static func phraseSteps(_ lesson: Lesson, before: [Lesson]) -> [LessonStep.Kind] {
        let sentences = lesson.sentences
        let earlier = before.filter { !$0.isCharacters }.flatMap { $0.sentences }
        let pool = (sentences + earlier).map { $0.asWord }
        let tokens = (sentences + earlier).flatMap { $0.tokens }
        var kinds: [LessonStep.Kind] = []

        func listen(_ sentence: Sentence) -> LessonStep.Kind {
            .listen(answer: sentence.asWord, options: options(for: sentence.asWord, in: pool))
        }

        for sentence in sentences.prefix(2) {
            kinds.append(.phrase(sentence))
        }
        if let first = sentences.first {
            kinds.append(listen(first))
        }
        for sentence in sentences.dropFirst(2) {
            kinds.append(.phrase(sentence))
            kinds.append(listen(sentence))
        }

        for sentence in sentences where sentence.tokens.count >= 2 {
            kinds.append(.build(sentence, bank: bank(for: sentence, extras: tokens), combine: false))
        }

        var pairs = sentences.map { $0.asWord }
        if let review = earlier.shuffled().first {
            pairs.append(review.asWord)
        }
        if pairs.count >= 2 {
            kinds.append(.match(pairs))
        }
        if sentences.count >= 2 {
            kinds.append(listen(sentences[1]))
        }
        if let first = sentences.first {
            kinds.append(.speak(first.asWord))
        }
        if !lesson.trace.isEmpty {
            kinds.append(.trace(lesson.trace))
        }
        return kinds
    }
}
