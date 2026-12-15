import Foundation

/// One screen of a lesson.
struct LessonStep: Identifiable {
    enum Kind {
        /// Meet a new word.
        case intro(Word)
        /// Hear a word, pick its meaning.
        case listen(answer: Word, options: [Word])
        /// Pair characters with meanings.
        case match([Word])
        /// Put the tiles in order to translate a sentence.
        case build(Sentence, bank: [String])
        /// Listen and repeat.
        case speak(Word)
        /// Trace a character.
        case trace(String)
    }

    let id: Int
    let kind: Kind
}

/// Turns a lesson's words and sentences into its sequence of exercises.
/// The order is always the same; only the wrong answers and the tile order are shuffled.
enum LessonEngine {
    static func steps(for lesson: Lesson, known: [Word]) -> [LessonStep] {
        let words = lesson.words
        let pool = words + known
        var kinds: [LessonStep.Kind] = []

        func listen(_ word: Word) -> LessonStep.Kind {
            let others = pool.filter { $0.hanzi != word.hanzi }.shuffled().prefix(3)
            return .listen(answer: word, options: (Array(others) + [word]).shuffled())
        }

        func build(_ sentence: Sentence) -> LessonStep.Kind {
            let extras = pool
                .map { $0.hanzi }
                .filter { !sentence.tokens.contains($0) }
                .shuffled()
                .prefix(2)
            return .build(sentence, bank: (sentence.tokens + Array(extras)).shuffled())
        }

        // Meet the first two words, then check the first one by ear.
        for word in words.prefix(2) {
            kinds.append(.intro(word))
        }
        if let first = words.first {
            kinds.append(listen(first))
        }

        // The remaining words, each checked right away.
        for word in words.dropFirst(2) {
            kinds.append(.intro(word))
            kinds.append(listen(word))
        }

        // Pair everything, with one older word mixed in when there is one.
        var pairs = words
        if let review = known.shuffled().first {
            pairs.append(review)
        }
        if pairs.count >= 2 {
            kinds.append(.match(pairs))
        }

        if let sentence = lesson.sentences.first {
            kinds.append(build(sentence))
        }
        if words.count >= 2 {
            kinds.append(listen(words[1]))
        }
        for sentence in lesson.sentences.dropFirst() {
            kinds.append(build(sentence))
        }

        if let first = words.first {
            kinds.append(.speak(first))
        }
        if !lesson.trace.isEmpty {
            kinds.append(.trace(lesson.trace))
        }

        return kinds.enumerated().map { LessonStep(id: $0.offset, kind: $0.element) }
    }
}
