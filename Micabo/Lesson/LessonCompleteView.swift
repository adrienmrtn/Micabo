import SwiftUI

/// End of lesson: stars, rewards, streak and the words just learned.
struct LessonCompleteView: View {
    let lesson: Lesson
    let earned: Int
    var correct: Int = 0
    var total: Int = 0
    let onContinue: () -> Void

    @EnvironmentObject private var model: AppModel

    private var words: [Word] { lesson.items }

    private var stars: Int {
        CelebrationHero<Mika>.stars(correct: correct, total: total)
    }

    private var title: String {
        guard total > 0 else { return String(localized: "Lesson complete!") }
        switch stars {
        case 3: return String(localized: "Perfect lesson!")
        case 2: return String(localized: "Great work!")
        default: return String(localized: "Lesson complete!")
        }
    }

    private var streakText: String {
        let days = model.streak
        if days <= 1 { return String(localized: "Day one of your streak. Come back tomorrow to make it two.") }
        return String(localized: "\(days) days in a row. Come back tomorrow to keep the flame alive.")
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                CelebrationHero(
                    top: .miBlue,
                    bottom: .miBlueDark,
                    stars: stars,
                    title: title,
                    hanzi: "你真棒！",
                    subtitle: String(localized: "Nǐ zhēn bàng · You’re doing great")
                ) {
                    Mika(mood: .bravo, width: 150)
                        .appearPop(delay: 0.05)
                }

                VStack(spacing: 0) {
                    HStack(spacing: 10) {
                        RewardTile(symbol: "diamond.fill", tint: .miBlue, fill: .miBlueSoft, value: earned, prefix: "+", label: String(localized: "points"), delay: 0.45)
                        RewardTile(symbol: "flame.fill", tint: .miOrange, fill: .miOrangeSoft, value: model.streak, label: String(localized: "day streak"), delay: 0.55)
                        RewardTile(symbol: "book.closed.fill", tint: .miGreen, fill: .miGreenSoft, value: words.count, label: lesson.isCharacters ? String(localized: "characters") : String(localized: "new items"), delay: 0.65)
                    }
                    .padding(.top, 20)

                    CheerBanner(symbol: "flame.fill", tint: .miOrange, fill: .miOrangeSoft, text: streakText)
                        .padding(.top, 12)
                        .appearUp(delay: 0.75)

                    HStack {
                        Eyebrow(String(localized: "You just learned"))
                        Spacer()
                    }
                    .padding(.top, 22)
                    .appearUp(delay: 0.8)

                    VStack(spacing: 0) {
                        ForEach(words.indices, id: \.self) { index in
                            let word = words[index]
                            HStack(spacing: 12) {
                                Text(word.hanzi)
                                    .font(.hanzi(22))
                                    .foregroundStyle(Color.miInk)
                                    .frame(minWidth: 66, alignment: .leading)
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(word.pinyin)
                                        .font(.mi(15, .heavy))
                                        .foregroundStyle(Color.miInk)
                                    Text(word.meaning)
                                        .font(.mi(13, .semibold))
                                        .foregroundStyle(Color.miMuted)
                                }
                                Spacer()
                                SpeakButton(text: word.hanzi)
                            }
                            .padding(.horizontal, 14)
                            .frame(minHeight: 60)
                            if index < words.count - 1 {
                                Divider().overlay(Color.miLine).padding(.leading, 14)
                            }
                        }
                    }
                    .cardBorder(radius: 20)
                    .padding(.top, 10)
                    .appearUp(delay: 0.85)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(alignment: .top) {
            Color.miBlue
                .frame(height: 320)
                .ignoresSafeArea(edges: .top)
        }
        .background(Color.white)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton(String(localized: "Continue"), action: onContinue)
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 12)
                .background(Color.white)
        }
        .onAppear { Haptics.success() }
    }
}

/// End of a review session.
struct ReviewCompleteView: View {
    let correct: Int
    let total: Int
    let onContinue: () -> Void

    @EnvironmentObject private var model: AppModel

    private var stars: Int {
        CelebrationHero<Mika>.stars(correct: correct, total: total)
    }

    private var title: String {
        if total == 0 { return String(localized: "All caught up!") }
        switch stars {
        case 3: return String(localized: "Memory of steel!")
        case 2: return String(localized: "Review done!")
        default: return String(localized: "Good effort!")
        }
    }

    private var message: String {
        if total == 0 { return String(localized: "Nothing to review right now. Enjoy the break.") }
        if correct == total { return String(localized: "Every answer was right. These words will come back later and later.") }
        if correct * 2 >= total { return String(localized: "The ones you missed will come back sooner, until they stick.") }
        return String(localized: "These words need a little more time. They will be back tomorrow, and so will you.")
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                CelebrationHero(
                    top: .miGreen,
                    bottom: .miGreenDark,
                    stars: total == 0 ? nil : stars,
                    title: title,
                    hanzi: "加油！",
                    subtitle: String(localized: "Jiāyóu · Keep it up")
                ) {
                    Mika(mood: stars >= 2 ? .bravo : .happy, width: 150)
                        .appearPop(delay: 0.05)
                }

                VStack(spacing: 0) {
                    HStack(spacing: 10) {
                        RewardTile(symbol: "checkmark", tint: .miGreen, fill: .miGreenSoft, value: correct, suffix: "/\(total)", label: String(localized: "correct"), delay: 0.45)
                        RewardTile(symbol: "diamond.fill", tint: .miBlue, fill: .miBlueSoft, value: correct, prefix: "+", label: String(localized: "points"), delay: 0.55)
                        RewardTile(symbol: "flame.fill", tint: .miOrange, fill: .miOrangeSoft, value: model.streak, label: String(localized: "day streak"), delay: 0.65)
                    }
                    .padding(.top, 20)

                    CheerBanner(symbol: "brain.head.profile", tint: .miGreenDark, fill: .miGreenSoft, text: message)
                        .padding(.top, 12)
                        .appearUp(delay: 0.75)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(alignment: .top) {
            Color.miGreen
                .frame(height: 320)
                .ignoresSafeArea(edges: .top)
        }
        .background(Color.white)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton(String(localized: "Continue"), action: onContinue)
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 12)
                .background(Color.white)
        }
        .onAppear { Haptics.success() }
    }
}

/// Chapter checkpoint result, built from the answers just given.
struct CheckpointView: View {
    /// Score, in percent, needed to pass.
    static let passMark = 70

    let chapter: Chapter
    let results: [StepResult]
    let onClose: () -> Void

    private struct SkillScore: Identifiable {
        let skill: LessonStep.Skill
        let correct: Int
        let total: Int
        var id: String { skill.rawValue }
        var passed: Bool { correct == total }
    }

    private var skills: [SkillScore] {
        LessonStep.Skill.allCases.compactMap { skill in
            let answers = results.filter { $0.skill == skill }
            guard !answers.isEmpty else { return nil }
            return SkillScore(skill: skill, correct: answers.filter { $0.correct }.count, total: answers.count)
        }
    }

    private var correct: Int { results.filter { $0.correct }.count }

    private var passed: Bool {
        !results.isEmpty && correct * 100 / results.count >= Self.passMark
    }

    private var next: Chapter? {
        ContentStore.shared.chapters.first { $0.number == chapter.number + 1 }
    }

    private var percent: Int {
        results.isEmpty ? 0 : correct * 100 / results.count
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                if passed {
                    CelebrationHero(
                        top: .miYellowSoft,
                        bottom: .miYellowPale,
                        foreground: .miInk,
                        rays: Color.miYellow.opacity(0.28),
                        title: percent == 100 ? String(localized: "Flawless checkpoint!") : String(localized: "Checkpoint passed!"),
                        hanzi: "太棒了！",
                        subtitle: String(localized: "Tài bàng le · Chapter \(chapter.number) · \(chapter.title)")
                    ) {
                        medal
                    }
                } else {
                    CelebrationHero(
                        top: .miBlueSoft,
                        bottom: .miBlueSoft,
                        foreground: .miInk,
                        festive: false,
                        title: String(localized: "So close!"),
                        hanzi: "再来一次！",
                        subtitle: String(localized: "Zài lái yí cì · One more try")
                    ) {
                        Mika(mood: .thinking, width: 140)
                            .appearPop(delay: 0.05)
                    }
                }

                VStack(spacing: 0) {
                    HStack(spacing: 10) {
                        RewardTile(symbol: "percent", tint: .miYellowDark, fill: .miYellowSoft, value: percent, suffix: "%", label: String(localized: "score"), delay: 0.45)
                        RewardTile(symbol: "checkmark", tint: .miGreen, fill: .miGreenSoft, value: correct, suffix: "/\(results.count)", label: String(localized: "correct"), delay: 0.55)
                        RewardTile(symbol: "diamond.fill", tint: .miBlue, fill: .miBlueSoft, value: passed ? 10 : 0, prefix: "+", label: String(localized: "points"), delay: 0.65)
                    }
                    .padding(.top, 20)

                    if !passed {
                        CheerBanner(
                            symbol: "arrow.clockwise",
                            tint: .miBlue,
                            fill: .miBlueSoft,
                            text: String(localized: "You need \(Self.passMark)% to pass. Replay the lessons you found hard, then come back: you are nearly there.")
                        )
                        .padding(.top, 12)
                        .appearUp(delay: 0.7)
                    }

                    VStack(spacing: 0) {
                        ForEach(Array(skills.enumerated()), id: \.element.id) { index, skill in
                            skillRow(skill, index: index)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .cardBorder(radius: 20)
                    .padding(.top, 14)
                    .appearUp(delay: 0.75)

                    if passed, let next {
                        HStack(spacing: 12) {
                            Text(next.lessons.first?.trace ?? "")
                                .font(.hanzi(22))
                                .foregroundStyle(Color.miInk)
                                .frame(width: 48, height: 48)
                                .background(.white, in: Circle())
                            VStack(alignment: .leading, spacing: 1) {
                                Eyebrow(String(localized: "Up next · Chapter \(next.number)"))
                                Text(next.title)
                                    .font(.mi(17, .black))
                                    .foregroundStyle(Color.miInk)
                            }
                            Spacer(minLength: 4)
                        }
                        .padding(14)
                        .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .padding(.top, 14)
                        .appearUp(delay: 0.85)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(alignment: .top) {
            (passed ? Color.miYellowSoft : Color.miBlueSoft)
                .frame(height: 320)
                .ignoresSafeArea(edges: .top)
        }
        .background(Color.white)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton(passed ? String(localized: "Continue") : String(localized: "Back to my path"), action: onClose)
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 12)
                .background(Color.white)
        }
        .onAppear {
            if passed { Haptics.success() } else { Haptics.warning() }
        }
    }

    private var medal: some View {
        ZStack {
            HStack(spacing: 18) {
                ribbon.rotationEffect(.degrees(14))
                ribbon.rotationEffect(.degrees(-14))
            }
            .offset(y: 44)
            Circle()
                .fill(Color.miYellow)
                .frame(width: 104, height: 104)
            Circle()
                .fill(Color.miYellowDark)
                .frame(width: 80, height: 80)
            Image(systemName: "star.fill")
                .font(.system(size: 42))
                .foregroundStyle(.white)
        }
        .frame(height: 150)
        .appearPop(delay: 0.05)
        .accessibilityHidden(true)
    }

    private var ribbon: some View {
        RoundedRectangle(cornerRadius: 3, style: .continuous)
            .fill(Color.miRed)
            .frame(width: 22, height: 46)
    }

    private func skillRow(_ skill: SkillScore, index: Int) -> some View {
        HStack(spacing: 12) {
            if skill.passed {
                CheckMark(size: 26, color: .miGreen)
            } else {
                Text("!")
                    .font(.mi(14, .black))
                    .foregroundStyle(Color.miYellowInk)
                    .frame(width: 26, height: 26)
                    .background(Color.miYellow, in: Circle())
            }
            HStack(spacing: 4) {
                Text(LocalizedStringKey(skill.skill.rawValue))
                    .font(.mi(15, .heavy))
                    .foregroundStyle(Color.miInk)
                if !skill.passed {
                    Text("· back in Review")
                        .font(.mi(12, .bold))
                        .foregroundStyle(Color.miYellowInk)
                }
            }
            Spacer()
            Text("\(skill.correct)/\(skill.total)")
                .font(.mi(14, .heavy))
                .foregroundStyle(Color.miMuted)
                .monospacedDigit()
        }
        .frame(minHeight: 44)
        .appearUp(delay: 0.45 + Double(index) * 0.06)
        .accessibilityElement(children: .combine)
    }
}
