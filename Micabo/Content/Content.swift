import SwiftUI

// MARK: - Model

/// One vocabulary item. `tone` is the tone of its first syllable (1–4, 5 for neutral).
struct Word: Codable, Hashable, Identifiable {
    let hanzi: String
    let pinyin: String
    let meaning: String
    let tone: Int
    /// Picture that hints at the meaning: "symbol:<SF Symbol name>" or "mika:<mood>". Optional.
    var art: String? = nil
    /// One line on where the character's shape comes from. Optional.
    var hint: String? = nil

    var id: String { hanzi }
}

/// A sentence, split into the tiles used by the "build the sentence" exercise.
struct Sentence: Codable, Hashable {
    let hanzi: String
    let pinyin: String
    let meaning: String
    let tokens: [String]
    /// Word-by-word reading, shown under the natural translation. Optional.
    var literal: String? = nil

    /// The sentence as a single item, for exercises that work on words.
    var asWord: Word {
        Word(hanzi: hanzi, pinyin: pinyin, meaning: meaning, tone: 0)
    }
}

/// A question and its answer, both sentences of the same lesson (by their characters).
struct Dialogue: Codable, Hashable {
    let ask: String
    let reply: String
}

/// A lesson is only words and sentences: the exercises are built from them by `LessonEngine`.
struct Lesson: Codable, Hashable, Identifiable {
    let id: String
    let title: String
    let words: [Word]
    let sentences: [Sentence]
    /// The character traced at the end of the lesson.
    let trace: String
    /// "characters": picture-like characters taught one by one. "phrases": whole sentences.
    var kind: String? = nil
    var dialogues: [Dialogue]? = nil

    var isCharacters: Bool { kind == "characters" }

    /// What the learner takes away: the characters, or the phrases when there are no single words.
    var items: [Word] {
        words.isEmpty ? sentences.map { $0.asWord } : words
    }
}

/// One sentence of a chapter story, with the picture shown above it (same format as `Word.art`).
struct StoryLine: Codable, Hashable {
    let hanzi: String
    let pinyin: String
    let meaning: String
    var art: String? = nil
}

/// A comprehension question on a story. `answer` is the index of the right option.
struct StoryQuestion: Codable, Hashable {
    let prompt: String
    let options: [String]
    let answer: Int
}

/// The short story that closes a chapter, written with the chapter's own words.
struct Story: Codable, Hashable {
    let title: String
    let lines: [StoryLine]
    let questions: [StoryQuestion]
}

/// A short card on Chinese culture, read between two lessons. Nothing to answer.
struct CultureNote: Codable, Hashable {
    let title: String
    /// One or two characters shown large, with their reading in `pinyin`.
    let glyph: String
    let pinyin: String
    let body: [String]
}

struct Chapter: Codable, Identifiable {
    let id: String
    let number: Int
    let title: String
    let hanzi: String
    let lessons: [Lesson]
    var story: Story? = nil
    var note: CultureNote? = nil
}

// MARK: - Store

/// Course content bundled with the app. Later this can be refreshed from the server:
/// the JSON files have the same shape as the planned tables.
/// Which translation of the course to load. The Chinese is the same; glosses and notes differ.
enum CourseLanguage {
    /// True when the app itself is running in French.
    static let isFrench = Bundle.main.preferredLocalizations.first?.hasPrefix("fr") == true

    /// The bundled file to read: the French one when there is one for this name.
    static func url(_ name: String) -> URL? {
        if isFrench, let french = Bundle.main.url(forResource: name + ".fr", withExtension: "json") {
            return french
        }
        return Bundle.main.url(forResource: name, withExtension: "json")
    }
}

final class ContentStore {
    static let shared = ContentStore()

    /// The 150 words of HSK 1, used for the level progress bar.
    static let levelWords: [String] = "爱 八 爸爸 杯子 北京 本 不客气 不 菜 茶 吃 出租车 打电话 大 的 点 电脑 电视 电影 东西 都 读 对不起 多 多少 儿子 二 饭店 飞机 分钟 高兴 个 工作 狗 汉语 好 号 喝 和 很 后面 回 会 几 家 叫 今天 九 开 看 看见 块 来 老师 了 冷 里 六 妈妈 吗 买 猫 没关系 没有 米饭 名字 明天 哪 哪儿 那 呢 能 你 年 女儿 朋友 漂亮 苹果 七 前面 钱 请 去 热 人 认识 三 商店 上 上午 少 谁 什么 十 时候 是 书 水 水果 睡觉 说 四 岁 他 她 太 天气 听 同学 喂 我 我们 五 喜欢 下 下午 下雨 先生 现在 想 小 小姐 些 写 谢谢 星期 学生 学习 学校 一 一点儿 衣服 医生 医院 椅子 有 月 再见 在 怎么 怎么样 这 中国 中午 住 桌子 字 昨天 坐 做"
        .split(separator: " ").map(String.init)

    static let levelWordCount = levelWords.count

    /// The HSK 1 words that appear in these lessons.
    func levelWords(in lessons: [Lesson]) -> Set<String> {
        let text = lessons
            .map { ($0.words.map(\.hanzi) + $0.sentences.map(\.hanzi)).joined(separator: " ") }
            .joined(separator: " ")
        guard !text.isEmpty else { return [] }
        return Set(Self.levelWords.filter { text.contains($0) })
    }

    /// The HSK 1 words met in the finished lessons.
    func levelWords(metIn completed: Set<String>) -> Set<String> {
        levelWords(in: lessons.filter { completed.contains($0.id) })
    }

    /// Reading and meaning of a word the course teaches, by its characters.
    func word(_ hanzi: String) -> Word? {
        wordIndex[hanzi]
    }

    private lazy var wordIndex: [String: Word] = {
        var index: [String: Word] = [:]
        for word in lessons.flatMap(\.words) where index[word.hanzi] == nil {
            index[word.hanzi] = word
        }
        return index
    }()

    let chapters: [Chapter]

    private init() {
        let names = (1...32).map { String(format: "chapter%02d", $0) }
        chapters = names.compactMap { name -> Chapter? in
            guard let url = CourseLanguage.url(name),
                  let data = try? Data(contentsOf: url) else { return nil }
            return try? JSONDecoder().decode(Chapter.self, from: data)
        }
    }

    var lessons: [Lesson] {
        chapters.flatMap { $0.lessons }
    }

    /// The sentence written with these characters, if the course has one.
    func sentence(_ hanzi: String) -> Sentence? {
        for lesson in lessons {
            if let found = lesson.sentences.first(where: { $0.hanzi == hanzi }) { return found }
        }
        return nil
    }

    /// Every character the course teaches to write, in course order, without repeats.
    var writableCharacters: [String] {
        var seen: Set<String> = []
        var result: [String] = []
        for lesson in lessons where !lesson.trace.isEmpty && !seen.contains(lesson.trace) {
            seen.insert(lesson.trace)
            result.append(lesson.trace)
        }
        return result
    }

    /// The lessons that come before this one, oldest first.
    func lessonsBefore(_ lesson: Lesson) -> [Lesson] {
        var result: [Lesson] = []
        for item in lessons {
            if item.id == lesson.id { break }
            result.append(item)
        }
        return result
    }
}

// MARK: - Extra modules

/// One piece of a character, with what it stands for.
struct CharacterPiece: Codable, Hashable {
    let piece: String
    let gloss: String
}

/// How a character splits into two pieces, and the story that links them.
struct CharacterParts: Codable, Hashable {
    let pinyin: String
    let meaning: String
    let parts: [CharacterPiece]
    let note: String
}

/// What the words of a lesson have in common, and earlier words that clearly do not fit.
struct OddTheme: Codable, Hashable {
    let theme: String
    let intruders: [String]
}

/// One true-or-false card: a word and the meaning shown next to it.
struct BlitzItem: Hashable {
    let word: Word
    let shown: String
    let isTrue: Bool
}

/// Hand-written data for the extra lesson modules (`extras.json`).
final class ExtrasStore {
    static let shared = ExtrasStore()

    private struct File: Codable {
        let parts: [String: CharacterParts]
        let odd: [String: OddTheme]
    }

    /// Characters that split into two pieces, by character.
    let parts: [String: CharacterParts]
    /// Odd-one-out themes, by lesson id.
    let odd: [String: OddTheme]

    private init() {
        if let url = CourseLanguage.url("extras"),
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(File.self, from: data) {
            parts = decoded.parts
            odd = decoded.odd
        } else {
            parts = [:]
            odd = [:]
        }
    }
}

// MARK: - Strokes

/// Stroke outlines and centre lines of one character, in a unit square (0…1, y down).
/// Data from Make Me a Hanzi (Arphic Public License, see strokes-LICENSE.txt).
struct CharacterStrokes: Codable {
    let strokes: [String]
    let medians: [[[Double]]]
    /// Reading and short meaning of the character on its own.
    var pinyin: String? = nil
    var meaning: String? = nil

    var count: Int { strokes.count }

    /// Centre line of one stroke as points in the unit square, in writing direction.
    func medianPoints(_ index: Int) -> [CGPoint] {
        guard medians.indices.contains(index) else { return [] }
        return medians[index].filter { $0.count >= 2 }.map { CGPoint(x: $0[0], y: $0[1]) }
    }

    /// The filled shape of one stroke.
    func outline(_ index: Int, side: CGFloat) -> Path {
        guard strokes.indices.contains(index) else { return Path() }
        return Self.path(from: strokes[index], side: side)
    }

    /// All strokes as one shape.
    func fullOutline(side: CGFloat) -> Path {
        var path = Path()
        for index in strokes.indices {
            path.addPath(outline(index, side: side))
        }
        return path
    }

    /// The centre line of one stroke, in writing direction.
    func median(_ index: Int, side: CGFloat) -> Path {
        var path = Path()
        guard medians.indices.contains(index) else { return path }
        let points = medians[index].filter { $0.count >= 2 }
        guard let first = points.first else { return path }
        path.move(to: CGPoint(x: first[0] * side, y: first[1] * side))
        for point in points.dropFirst() {
            path.addLine(to: CGPoint(x: point[0] * side, y: point[1] * side))
        }
        return path
    }

    private static func path(from text: String, side: CGFloat) -> Path {
        var path = Path()
        let parts = text.split(separator: " ").map { String($0) }
        var index = 0

        func point() -> CGPoint? {
            guard index + 1 < parts.count,
                  let x = Double(parts[index]),
                  let y = Double(parts[index + 1]) else { return nil }
            index += 2
            return CGPoint(x: x * side, y: y * side)
        }

        while index < parts.count {
            let command = parts[index]
            index += 1
            switch command {
            case "M":
                guard let end = point() else { return path }
                path.move(to: end)
            case "L":
                guard let end = point() else { return path }
                path.addLine(to: end)
            case "Q":
                guard let control = point(), let end = point() else { return path }
                path.addQuadCurve(to: end, control: control)
            case "C":
                guard let first = point(), let second = point(), let end = point() else { return path }
                path.addCurve(to: end, control1: first, control2: second)
            case "Z":
                path.closeSubpath()
            default:
                break
            }
        }
        return path
    }
}

final class StrokeStore {
    static let shared = StrokeStore()

    private let characters: [String: CharacterStrokes]

    private init() {
        if let url = Bundle.main.url(forResource: "strokes", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           var decoded = try? JSONDecoder().decode([String: CharacterStrokes].self, from: data) {
            // The stroke data is shared; only the short meanings are translated.
            if CourseLanguage.isFrench,
               let frenchURL = Bundle.main.url(forResource: "strokes.fr", withExtension: "json"),
               let frenchData = try? Data(contentsOf: frenchURL),
               let meanings = try? JSONDecoder().decode([String: String].self, from: frenchData) {
                for (character, meaning) in meanings {
                    decoded[character]?.meaning = meaning
                }
            }
            characters = decoded
        } else {
            characters = [:]
        }
    }

    func strokes(for character: String) -> CharacterStrokes? {
        characters[character]
    }
}
