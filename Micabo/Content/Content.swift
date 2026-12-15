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

    var id: String { hanzi }
}

/// A sentence, split into the tiles used by the "build the sentence" exercise.
struct Sentence: Codable, Hashable {
    let hanzi: String
    let pinyin: String
    let meaning: String
    let tokens: [String]
}

/// A lesson is only words and sentences: the exercises are built from them by `LessonEngine`.
struct Lesson: Codable, Hashable, Identifiable {
    let id: String
    let title: String
    let words: [Word]
    let sentences: [Sentence]
    /// The character traced at the end of the lesson.
    let trace: String
}

struct Chapter: Codable, Identifiable {
    let id: String
    let number: Int
    let title: String
    let hanzi: String
    let lessons: [Lesson]
}

// MARK: - Store

/// Course content bundled with the app. Later this can be refreshed from the server:
/// the JSON files have the same shape as the planned tables.
final class ContentStore {
    static let shared = ContentStore()

    /// Words in HSK 1, used for the level progress bar.
    static let levelWordCount = 150

    let chapters: [Chapter]

    private init() {
        let names = ["chapter01"]
        chapters = names.compactMap { name -> Chapter? in
            guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
                  let data = try? Data(contentsOf: url) else { return nil }
            return try? JSONDecoder().decode(Chapter.self, from: data)
        }
    }

    var lessons: [Lesson] {
        chapters.flatMap { $0.lessons }
    }

    /// Every word taught before this lesson, oldest first.
    func wordsBefore(_ lesson: Lesson) -> [Word] {
        var result: [Word] = []
        for item in lessons {
            if item.id == lesson.id { break }
            result.append(contentsOf: item.words)
        }
        return result
    }
}

// MARK: - Strokes

/// Stroke outlines and centre lines of one character, in a unit square (0…1, y down).
/// Data from Make Me a Hanzi (Arphic Public License, see strokes-LICENSE.txt).
struct CharacterStrokes: Codable {
    let strokes: [String]
    let medians: [[[Double]]]

    var count: Int { strokes.count }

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
           let decoded = try? JSONDecoder().decode([String: CharacterStrokes].self, from: data) {
            characters = decoded
        } else {
            characters = [:]
        }
    }

    func strokes(for character: String) -> CharacterStrokes? {
        characters[character]
    }
}
