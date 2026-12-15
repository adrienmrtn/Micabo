import SwiftUI

/// App-wide state. Everything here is placeholder data for the shell:
/// swap the stored values for a real backend / persistence layer later.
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

    // Placeholder progress shown across the app.
    @Published var streak = 12
    @Published var isPremium = false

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
        Haptics.isEnabled = haptics
        Speaker.shared.isEnabled = sound
    }

    /// Records a finished lesson and its points.
    func complete(_ lesson: Lesson, points: Int) {
        completedLessons.insert(lesson.id)
        gems += points
    }

    /// Words taught by the lessons finished so far.
    var learnedWords: [Word] {
        ContentStore.shared.lessons
            .filter { completedLessons.contains($0.id) }
            .flatMap { $0.words }
    }

    /// Name used in copy. Falls back to a neutral word when the user skipped the name step.
    var displayName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "friend" : trimmed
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
    }
}
