import SwiftUI

/// App-wide state, kept on the device in `UserDefaults`.
/// How well one word or phrase is known. `box` goes from 1 (new or just missed) to 5 (solid);
/// each correct answer moves it up one box and pushes the next review further away.
struct ItemProgress: Codable, Equatable {
    var box: Int
    var due: Date
    var seen: Int = 0
    var misses: Int = 0

    /// Days to wait before the next review, by box.
    static let intervals: [Double] = [0, 1, 2, 4, 8, 16]
}

/// Everything the learner has earned, in the shape saved to their account.
struct ProgressSnapshot: Codable, Equatable {
    var name = ""
    var completedLessons: [String] = []
    var gems = 0
    var progress: [String: ItemProgress] = [:]
    var saved: [String] = []
    var activity: [String: Int] = [:]
    var lessonDates: [String: Date] = [:]
    var written: [String: Int] = [:]
    var checkpoints: [String: Int] = [:]
    var storiesRead: [String] = []
    var notesRead: [String] = []

    init() {}

    /// Tolerant of missing fields, so an older snapshot still loads after the app gains new ones.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = (try? container.decodeIfPresent(String.self, forKey: .name)) ?? ""
        completedLessons = (try? container.decodeIfPresent([String].self, forKey: .completedLessons)) ?? []
        gems = (try? container.decodeIfPresent(Int.self, forKey: .gems)) ?? 0
        progress = (try? container.decodeIfPresent([String: ItemProgress].self, forKey: .progress)) ?? [:]
        saved = (try? container.decodeIfPresent([String].self, forKey: .saved)) ?? []
        activity = (try? container.decodeIfPresent([String: Int].self, forKey: .activity)) ?? [:]
        lessonDates = (try? container.decodeIfPresent([String: Date].self, forKey: .lessonDates)) ?? [:]
        written = (try? container.decodeIfPresent([String: Int].self, forKey: .written)) ?? [:]
        checkpoints = (try? container.decodeIfPresent([String: Int].self, forKey: .checkpoints)) ?? [:]
        storiesRead = (try? container.decodeIfPresent([String].self, forKey: .storiesRead)) ?? []
        notesRead = (try? container.decodeIfPresent([String].self, forKey: .notesRead)) ?? []
    }

    static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        return encoder
    }()

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return decoder
    }()
}

final class AppModel: ObservableObject {
    private let defaults = UserDefaults.standard

    @Published var hasOnboarded: Bool {
        didSet { defaults.set(hasOnboarded, forKey: Keys.hasOnboarded) }
    }
    @Published var name: String {
        didSet { defaults.set(name, forKey: Keys.name) }
    }
    @Published var dailyMinutes: Int {
        didSet { defaults.set(dailyMinutes, forKey: Keys.dailyMinutes) }
    }
    @Published var hapticsEnabled: Bool {
        didSet {
            defaults.set(hapticsEnabled, forKey: Keys.haptics)
            Haptics.isEnabled = hapticsEnabled
        }
    }
    @Published var soundEnabled: Bool {
        didSet {
            defaults.set(soundEnabled, forKey: Keys.sound)
            Speaker.shared.isEnabled = soundEnabled
        }
    }
    @Published var remindersEnabled: Bool {
        didSet { defaults.set(remindersEnabled, forKey: Keys.reminders) }
    }
    @Published var reminderTime: Date {
        didSet { defaults.set(reminderTime.timeIntervalSince1970, forKey: Keys.reminderTime) }
    }

    /// Ids of the lessons finished at least once.
    @Published var completedLessons: Set<String> {
        didSet { defaults.set(Array(completedLessons), forKey: Keys.completedLessons) }
    }
    @Published var gems: Int {
        didSet { defaults.set(gems, forKey: Keys.gems) }
    }

    /// Spaced-repetition state of every learned word or phrase, by its characters.
    @Published var progress: [String: ItemProgress] {
        didSet { save(progress, Keys.progress) }
    }
    /// Words the learner bookmarked in Review.
    @Published var saved: Set<String> {
        didSet { defaults.set(Array(saved), forKey: Keys.saved) }
    }
    /// Exercises answered per day ("yyyy-MM-dd").
    @Published var activity: [String: Int] {
        didSet { save(activity, Keys.activity) }
    }
    /// When each lesson was first finished.
    @Published var lessonDates: [String: Date] {
        didSet { save(lessonDates, Keys.lessonDates) }
    }
    /// How many times each character was traced to the end.
    @Published var written: [String: Int] {
        didSet { save(written, Keys.written) }
    }
    /// Best checkpoint score per chapter, in percent.
    @Published var checkpoints: [String: Int] {
        didSet { save(checkpoints, Keys.checkpoints) }
    }

    /// Chapters whose story was read to the end, and whose culture note was opened.
    @Published var storiesRead: Set<String> {
        didSet { defaults.set(Array(storiesRead), forKey: Keys.storiesRead) }
    }
    @Published var notesRead: Set<String> {
        didSet { defaults.set(Array(notesRead), forKey: Keys.notesRead) }
    }

    @Published var isPremium = false

    // MARK: Hearts

    /// Free learners have three hearts. A mistake in a lesson costs one; one comes back every
    /// three hours, and finishing a review wins one back. Premium has no limit.
    static let maxHearts = 3
    static let heartInterval: TimeInterval = 3 * 60 * 60

    @Published private(set) var hearts = AppModel.maxHearts
    /// When the wait for the next heart started. Nil while the hearts are full.
    private var heartAnchor: Date?

    var hasHearts: Bool { isPremium || hearts > 0 }

    var nextHeartDate: Date? {
        guard !isPremium, hearts < Self.maxHearts, let heartAnchor else { return nil }
        return heartAnchor.addingTimeInterval(Self.heartInterval)
    }

    /// Hearts and anchor after the hearts that came back since `anchor`.
    private static func refilled(hearts: Int, anchor: Date?, now: Date) -> (hearts: Int, anchor: Date?) {
        guard hearts < maxHearts, let anchor else { return (min(hearts, maxHearts), nil) }
        let back = Int(max(0, now.timeIntervalSince(anchor)) / heartInterval)
        guard back > 0 else { return (hearts, anchor) }
        let total = min(maxHearts, hearts + back)
        return (total, total == maxHearts ? nil : anchor.addingTimeInterval(Double(back) * heartInterval))
    }

    private func setHearts(_ value: Int, anchor: Date?) {
        if hearts != value { hearts = value }
        heartAnchor = anchor
        defaults.set(value, forKey: Keys.hearts)
        defaults.set(anchor?.timeIntervalSince1970 ?? 0, forKey: Keys.heartAnchor)
    }

    /// Gives back the hearts earned by waiting. Call when a screen that shows them appears.
    func refreshHearts(now: Date = Date()) {
        let state = Self.refilled(hearts: hearts, anchor: heartAnchor, now: now)
        setHearts(state.hearts, anchor: state.anchor)
    }

    func loseHeart(now: Date = Date()) {
        guard !isPremium else { return }
        refreshHearts(now: now)
        guard hearts > 0 else { return }
        setHearts(hearts - 1, anchor: heartAnchor ?? now)
    }

    func earnHeart() {
        refreshHearts()
        guard hearts < Self.maxHearts else { return }
        let total = hearts + 1
        setHearts(total, anchor: total == Self.maxHearts ? nil : heartAnchor)
    }

    init() {
        let defaults = UserDefaults.standard
        hasOnboarded = defaults.bool(forKey: Keys.hasOnboarded)
        name = defaults.string(forKey: Keys.name) ?? ""
        let minutes = defaults.integer(forKey: Keys.dailyMinutes)
        dailyMinutes = minutes == 0 ? 10 : minutes
        let haptics = defaults.object(forKey: Keys.haptics) as? Bool ?? true
        let sound = defaults.object(forKey: Keys.sound) as? Bool ?? true
        hapticsEnabled = haptics
        soundEnabled = sound
        remindersEnabled = defaults.bool(forKey: Keys.reminders)
        let stored = defaults.double(forKey: Keys.reminderTime)
        reminderTime = stored > 0
            ? Date(timeIntervalSince1970: stored)
            : (Calendar.current.date(bySettingHour: 19, minute: 0, second: 0, of: Date()) ?? Date())
        completedLessons = Set(defaults.stringArray(forKey: Keys.completedLessons) ?? [])
        gems = defaults.integer(forKey: Keys.gems)
        progress = Self.load(Keys.progress) ?? [:]
        saved = Set(defaults.stringArray(forKey: Keys.saved) ?? [])
        activity = Self.load(Keys.activity) ?? [:]
        lessonDates = Self.load(Keys.lessonDates) ?? [:]
        written = Self.load(Keys.written) ?? [:]
        checkpoints = Self.load(Keys.checkpoints) ?? [:]
        storiesRead = Set(defaults.stringArray(forKey: Keys.storiesRead) ?? [])
        notesRead = Set(defaults.stringArray(forKey: Keys.notesRead) ?? [])
        let storedHearts = defaults.object(forKey: Keys.hearts) as? Int ?? Self.maxHearts
        let storedAnchor = defaults.double(forKey: Keys.heartAnchor)
        let heartState = Self.refilled(
            hearts: max(0, storedHearts),
            anchor: storedAnchor > 0 ? Date(timeIntervalSince1970: storedAnchor) : nil,
            now: Date()
        )
        hearts = heartState.hearts
        heartAnchor = heartState.anchor
        Haptics.isEnabled = haptics
        Speaker.shared.isEnabled = sound
    }

    private func save<Value: Encodable>(_ value: Value, _ key: String) {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }

    private static func load<Value: Decodable>(_ key: String) -> Value? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(Value.self, from: data)
    }

    // MARK: Account sync

    /// The progress as it is saved to the learner's account.
    func snapshot() -> ProgressSnapshot {
        var snapshot = ProgressSnapshot()
        snapshot.name = name
        snapshot.completedLessons = completedLessons.sorted()
        snapshot.gems = gems
        snapshot.progress = progress
        snapshot.saved = saved.sorted()
        snapshot.activity = activity
        snapshot.lessonDates = lessonDates
        snapshot.written = written
        snapshot.checkpoints = checkpoints
        snapshot.storiesRead = storiesRead.sorted()
        snapshot.notesRead = notesRead.sorted()
        return snapshot
    }

    /// Folds in the progress saved on the account. Nothing is ever lost: sets are joined,
    /// counts keep the larger value, and each word keeps the state that has seen more reviews.
    func merge(_ remote: ProgressSnapshot) {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !remote.name.isEmpty {
            name = remote.name
        }
        let lessons = completedLessons.union(remote.completedLessons)
        if lessons != completedLessons { completedLessons = lessons }
        if remote.gems > gems { gems = remote.gems }

        var items = progress
        for (key, theirs) in remote.progress {
            if let ours = items[key], ours.seen >= theirs.seen { continue }
            items[key] = theirs
        }
        if items != progress { progress = items }

        let kept = saved.union(remote.saved)
        if kept != saved { saved = kept }

        let days = activity.merging(remote.activity) { max($0, $1) }
        if days != activity { activity = days }
        let dates = lessonDates.merging(remote.lessonDates) { min($0, $1) }
        if dates != lessonDates { lessonDates = dates }
        let traced = written.merging(remote.written) { max($0, $1) }
        if traced != written { written = traced }
        let scores = checkpoints.merging(remote.checkpoints) { max($0, $1) }
        if scores != checkpoints { checkpoints = scores }

        let stories = storiesRead.union(remote.storiesRead)
        if stories != storiesRead { storiesRead = stories }
        let notes = notesRead.union(remote.notesRead)
        if notes != notesRead { notesRead = notes }
    }

    // MARK: Lessons

    /// Records a finished lesson and its points. Its words enter Review, due tomorrow.
    func complete(_ lesson: Lesson, points: Int) {
        completedLessons.insert(lesson.id)
        gems += points
        if lessonDates[lesson.id] == nil {
            lessonDates[lesson.id] = Date()
        }
        var updated = progress
        for item in lesson.items where updated[item.hanzi] == nil {
            updated[item.hanzi] = ItemProgress(box: 1, due: Date().addingTimeInterval(86_400))
        }
        progress = updated
        // Finishing a lesson counts for the day even if every exercise was an introduction.
        if activity[Self.dayKey(Date())] == nil { recordActivity() }
    }

    // MARK: Review

    /// Records one answer about a learned word: up a box when right, back to the first when wrong.
    /// Words that are not learned yet are ignored.
    func record(_ hanzi: String, correct: Bool) {
        guard var item = progress[hanzi] else { return }
        item.seen += 1
        if correct {
            item.box = min(item.box + 1, ItemProgress.intervals.count - 1)
            item.due = Date().addingTimeInterval(ItemProgress.intervals[item.box] * 86_400)
        } else {
            item.misses += 1
            item.box = 1
            item.due = Date()
        }
        progress[hanzi] = item
    }

    /// 1 (weak) to 4 (strong).
    func strength(of hanzi: String) -> Int {
        min(max(progress[hanzi]?.box ?? 1, 1), 4)
    }

    /// Learned words and phrases, oldest first, without repeats.
    var learnedItems: [Word] {
        var seen: Set<String> = []
        return learnedWords.filter { seen.insert($0.hanzi).inserted }
    }

    /// Learned items whose review date has come, most overdue first.
    var dueItems: [Word] {
        let now = Date()
        return learnedItems
            .filter { (progress[$0.hanzi]?.due ?? now) <= now }
            .sorted { (progress[$0.hanzi]?.due ?? now) < (progress[$1.hanzi]?.due ?? now) }
    }

    /// What a review session should cover: what is due, topped up with the weakest items.
    var reviewQueue: [Word] {
        var queue = Array(dueItems.prefix(12))
        if queue.count < 6 {
            let taken = Set(queue.map { $0.hanzi })
            let weakest = learnedItems
                .filter { !taken.contains($0.hanzi) }
                .sorted { (progress[$0.hanzi]?.box ?? 1) < (progress[$1.hanzi]?.box ?? 1) }
            queue.append(contentsOf: weakest.prefix(6 - queue.count))
        }
        return queue
    }

    // MARK: Activity and streak

    static func dayKey(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    func recordActivity(_ count: Int = 1) {
        activity[Self.dayKey(Date()), default: 0] += count
    }

    func activity(on date: Date) -> Int {
        activity[Self.dayKey(date)] ?? 0
    }

    /// Days in a row with at least one exercise, ending today (or yesterday if today is still empty).
    var streak: Int {
        let calendar = Calendar.current
        var day = calendar.startOfDay(for: Date())
        if activity(on: day) == 0 {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day) else { return 0 }
            day = yesterday
        }
        var count = 0
        while activity(on: day) > 0 {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    // MARK: Writing

    /// Characters the learner can practise: those traced in finished lessons, in course order.
    var learnedCharacters: [String] {
        var seen: Set<String> = []
        var result: [String] = []
        for lesson in ContentStore.shared.lessons
        where completedLessons.contains(lesson.id) && !lesson.trace.isEmpty && !seen.contains(lesson.trace) {
            seen.insert(lesson.trace)
            result.append(lesson.trace)
        }
        return result
    }

    /// Records a story read to the end. Returns the points earned: five the first time, none after.
    func finishStory(_ chapterID: String) -> Int {
        recordActivity()
        guard !storiesRead.contains(chapterID) else { return 0 }
        storiesRead.insert(chapterID)
        gems += 5
        return 5
    }

    func markWritten(_ character: String) {
        written[character, default: 0] += 1
        recordActivity()
    }

    /// Words taught by the lessons finished so far.
    var learnedWords: [Word] {
        ContentStore.shared.lessons
            .filter { completedLessons.contains($0.id) }
            .flatMap { $0.items }
    }

    /// Name used in copy. Falls back to a neutral word when the user skipped the name step.
    var displayName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? String(localized: "friend") : trimmed
    }

    var initial: String {
        String(displayName.prefix(1)).uppercased()
    }

    func resetOnboarding() {
        hasOnboarded = false
    }

    private enum Keys {
        static let hasOnboarded = "hasOnboarded"
        static let name = "name"
        static let dailyMinutes = "dailyMinutes"
        static let haptics = "hapticsEnabled"
        static let sound = "soundEnabled"
        static let reminders = "remindersEnabled"
        static let reminderTime = "reminderTime"
        static let completedLessons = "completedLessons"
        static let gems = "gems"
        static let progress = "itemProgress"
        static let saved = "savedWords"
        static let activity = "activityByDay"
        static let lessonDates = "lessonDates"
        static let written = "writtenCharacters"
        static let checkpoints = "checkpointScores"
        static let storiesRead = "storiesRead"
        static let notesRead = "notesRead"
        static let hearts = "hearts"
        static let heartAnchor = "heartAnchor"
    }
}
