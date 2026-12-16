import SwiftUI

/// End of lesson: rewards, streak and the words just learned.
struct LessonCompleteView: View {
    let lesson: Lesson
    let earned: Int
    let onContinue: () -> Void

    @EnvironmentObject private var model: AppModel
    @State private var points = 0

    private var words: [(hanzi: String, pinyin: String, note: String)] {
        lesson.items.map { (hanzi: $0.hanzi, pinyin: $0.pinyin, note: $0.meaning) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                hero
                    .padding(.top, 28)

                VStack(spacing: 4) {
                    Text("Lesson complete!")
                        .font(.mi(30, .black))
                        .foregroundStyle(Color.miInk)
                    Text("你真棒！")
                        .font(.hanzi(18))
                        .foregroundStyle(Color.miBlue)
                    Text("Nǐ zhēn bàng · You're doing great")
                        .font(.mi(14, .bold))
                        .foregroundStyle(Color.miMuted)
                }
                .multilineTextAlignment(.center)
                .padding(.top, 14)
                .appearUp(delay: 0.25)

                HStack(spacing: 10) {
                    stat(symbol: "diamond.fill", tint: .miBlue, fill: .miBlueSoft, value: "+\(points)", label: "points")
                    stat(symbol: "flame.fill", tint: .miOrange, fill: .miOrangeSoft, value: "\(model.streak)", label: "day streak")
                    stat(symbol: "book.closed.fill", tint: .miGreenDark, fill: .miGreenSoft, value: "\(words.count)", label: "new words")
                }
                .padding(.top, 22)
                .appearUp(delay: 0.4)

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
                                Text(word.note)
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
                .padding(.top, 18)
                .appearUp(delay: 0.55)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(alignment: .top) {
            ConfettiView()
                .frame(height: 420)
                .mask(LinearGradient(colors: [.black, .black, .clear], startPoint: .top, endPoint: .bottom))
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton("Continue", action: onContinue)
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 12)
                .background(Color.white)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.9).delay(0.5)) { points = earned }
        }
    }

    private var hero: some View {
        Mika(mood: .bravo, width: 160)
            .frame(height: 156)
        .appearPop(delay: 0.05)
        .accessibilityHidden(true)
    }

    private func stat(symbol: String, tint: Color, fill: Color, value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Image(systemName: symbol)
                .font(.system(size: 18))
                .foregroundStyle(tint)
            Text(value)
                .font(.mi(20, .black))
                .foregroundStyle(Color.miInk)
                .monospacedDigit()
                .contentTransition(.numericText())
            Text(label)
                .font(.mi(12, .bold))
                .foregroundStyle(Color.miInk2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(fill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// End of a review session.
struct ReviewCompleteView: View {
    let correct: Int
    let total: Int
    let onContinue: () -> Void

    @EnvironmentObject private var model: AppModel

    private var message: String {
        if total == 0 { return "Nothing to review right now." }
        if correct == total { return "Every answer was right." }
        if correct * 2 >= total { return "The ones you missed will come back sooner." }
        return "These words need a little more time. They will come back tomorrow."
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 20)
            Mika(mood: correct * 2 >= total ? .bravo : .happy, width: 150)
                .appearPop(delay: 0.05)
            Text("Review done!")
                .font(.mi(30, .black))
                .foregroundStyle(Color.miInk)
                .padding(.top, 14)
                .appearUp(delay: 0.2)
            Text(message)
                .font(.mi(15, .bold))
                .foregroundStyle(Color.miMuted)
                .multilineTextAlignment(.center)
                .padding(.top, 4)
                .padding(.horizontal, 32)
                .appearUp(delay: 0.25)

            HStack(spacing: 10) {
                tile(symbol: "checkmark.circle.fill", tint: .miGreen, fill: .miGreenSoft, value: "\(correct)/\(total)", label: "correct")
                tile(symbol: "diamond.fill", tint: .miBlue, fill: .miBlueSoft, value: "+\(correct)", label: "points")
                tile(symbol: "flame.fill", tint: .miOrange, fill: .miOrangeSoft, value: "\(model.streak)", label: "day streak")
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .appearUp(delay: 0.35)
            Spacer(minLength: 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton("Continue", action: onContinue)
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 12)
        }
    }

    private func tile(symbol: String, tint: Color, fill: Color, value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Image(systemName: symbol)
                .font(.system(size: 18))
                .foregroundStyle(tint)
            Text(value)
                .font(.mi(20, .black))
                .foregroundStyle(Color.miInk)
                .monospacedDigit()
            Text(label)
                .font(.mi(12, .bold))
                .foregroundStyle(Color.miInk2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(fill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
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

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                medal
                    .padding(.top, 8)
                    .saturation(passed ? 1 : 0.15)

                Text(passed ? "Checkpoint passed!" : "Not quite yet")
                    .font(.mi(28, .black))
                    .foregroundStyle(Color.miInk)
                    .padding(.top, 10)
                    .appearUp(delay: 0.25)
                Text("Chapter \(chapter.number) · \(chapter.title) · \(correct)/\(results.count)")
                    .font(.mi(15, .bold))
                    .foregroundStyle(Color.miYellowInk)
                    .multilineTextAlignment(.center)
                    .padding(.top, 2)
                    .appearUp(delay: 0.3)
                if !passed {
                    Text("You need \(Self.passMark)% to pass. Replay the lessons you found hard, then try again.")
                        .font(.mi(14, .semibold))
                        .foregroundStyle(Color.miMuted)
                        .multilineTextAlignment(.center)
                        .padding(.top, 8)
                        .appearUp(delay: 0.35)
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
                .padding(.top, 22)
                .appearUp(delay: 0.4)

                if passed, let next {
                    HStack(spacing: 12) {
                        Text(next.lessons.first?.trace ?? "")
                            .font(.hanzi(22))
                            .foregroundStyle(Color.miInk)
                            .frame(width: 48, height: 48)
                            .background(.white, in: Circle())
                        VStack(alignment: .leading, spacing: 1) {
                            Eyebrow("Up next · Chapter \(next.number)")
                            Text(next.title)
                                .font(.mi(17, .black))
                                .foregroundStyle(Color.miInk)
                        }
                        Spacer(minLength: 4)
                    }
                    .padding(14)
                    .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .padding(.top, 14)
                    .appearUp(delay: 0.5)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(alignment: .top) {
            Color.miYellowSoft
                .frame(height: 300)
                .ignoresSafeArea(edges: .top)
        }
        .background(Color.white)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton(passed ? "Continue" : "Back to my path", action: onClose)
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
                Text(skill.skill.rawValue)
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
