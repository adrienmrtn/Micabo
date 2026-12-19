import SwiftUI

/// Home tab: the planet of HSK 1 words, and the next lesson that will light a few more.
struct LearnView: View {
    @EnvironmentObject private var model: AppModel
    @State private var activeLesson: Lesson?
    @State private var showHearts = false
    @State private var showPath = false
    @State private var selected: String?
    /// The learned words the planet has already shown. Anything newer bounces in.
    @State private var shownLearned: Set<String>?
    @State private var fresh: Set<String> = []
    @State private var freshStart = Date.distantPast

    var body: some View {
        let learned = ContentStore.shared.levelWords(metIn: model.completedLessons)
        let upcoming = nextWords(notIn: learned)

        VStack(spacing: 0) {
            topBar
                .padding(.horizontal, 16)
                .padding(.top, 6)
            levelProgress(learned.count)
                .padding(.horizontal, 20)
                .padding(.top, 14)
            WordPlanet(
                learned: learned,
                next: Set(upcoming),
                fresh: fresh,
                freshStart: freshStart,
                selected: $selected
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .bottom) { wordBubble }
            lessonCard(upcoming)
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
        }
        .background(Color.miFill.ignoresSafeArea())
        .onAppear {
            model.refreshHearts()
            settle()
        }
        .sheet(isPresented: $showHearts) {
            HeartsView(blocking: false) { showHearts = false }
                .presentationDetents([.medium, .large])
        }
        .fullScreenCover(item: $activeLesson, onDismiss: settle) { lesson in
            LessonFlowView(lesson: lesson)
        }
        .sheet(isPresented: $showPath, onDismiss: settle) {
            CoursePathView()
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: Progress

    /// The chapter the learner is working through: the first one with a lesson left.
    private var chapter: Chapter? {
        ContentStore.shared.chapters.first { chapter in
            chapter.lessons.contains { !model.completedLessons.contains($0.id) }
        }
    }

    private var lesson: Lesson? {
        chapter?.lessons.first { !model.completedLessons.contains($0.id) }
    }

    /// The HSK 1 words the next lesson will add, in the order of the level list.
    private func nextWords(notIn learned: Set<String>) -> [String] {
        guard let lesson else { return [] }
        let found = ContentStore.shared.levelWords(in: [lesson]).subtracting(learned)
        return ContentStore.levelWords.filter { found.contains($0) }
    }

    /// Makes the words won since the planet was last seen bounce in.
    private func settle() {
        let now = ContentStore.shared.levelWords(metIn: model.completedLessons)
        defer { shownLearned = now }
        guard let before = shownLearned else { return }
        let gained = now.subtracting(before)
        // A whole account restored at once is not a celebration.
        guard !gained.isEmpty, gained.count <= 12 else { return }
        selected = nil
        fresh = gained
        let start = Date()
        freshStart = start
        Haptics.success()
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
            if freshStart == start { fresh = [] }
        }
    }

    // MARK: Top

    private var topBar: some View {
        HStack {
            Button {
                showHearts = true
            } label: {
                HeartsBadge(count: model.hearts, unlimited: model.isPremium)
                    .pill()
            }
            .buttonStyle(PressableStyle(scale: 0.94))
            Spacer()
            StreakBadge(count: model.streak)
                .pill()
        }
        .overlay {
            Text("HSK 1")
                .font(.mi(16, .black))
                .foregroundStyle(Color.miInk)
        }
    }

    private func levelProgress(_ count: Int) -> some View {
        let total = ContentStore.levelWordCount
        return HStack(spacing: 12) {
            ProgressBar(
                value: Double(count) / Double(max(total, 1)),
                height: 12,
                tint: .miBlue,
                track: Color(hex: 0xDDE4EA)
            )
            Text("\(count) / \(total) words")
                .font(.mi(15, .black))
                .foregroundStyle(Color.miInk)
                .monospacedDigit()
                .contentTransition(.numericText())
        }
    }

    // MARK: Word bubble

    @ViewBuilder
    private var wordBubble: some View {
        if let selected {
            let word = ContentStore.shared.word(selected)
            Button {
                withAnimation(.miSnappy) { self.selected = nil }
            } label: {
                HStack(spacing: 10) {
                    Text(selected)
                        .font(.hanzi(21, .heavy))
                        .foregroundStyle(.white)
                    if let word {
                        Text(word.pinyin)
                            .font(.mi(15, .black))
                            .foregroundStyle(Color(hex: 0xFFD84D))
                        Text(word.meaning)
                            .font(.mi(15, .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                }
                .padding(.horizontal, 16)
                .frame(height: 42)
                .background(Color.miNavy, in: Capsule())
            }
            .buttonStyle(PressableStyle(scale: 0.96))
            .padding(.horizontal, 20)
            .padding(.bottom, 6)
            .transition(.scale(scale: 0.9).combined(with: .opacity))
            .accessibilityHint("Closes this word")
        }
    }

    // MARK: Next lesson

    private func lessonCard(_ upcoming: [String]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let chapter, let lesson {
                let number = (chapter.lessons.firstIndex { $0.id == lesson.id } ?? 0) + 1
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(lesson.title)
                        .font(.mi(21, .black))
                        .foregroundStyle(Color.miInk)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Button {
                        showPath = true
                    } label: {
                        HStack(spacing: 4) {
                            Text("Lesson \(number) of \(chapter.lessons.count)")
                            Image(systemName: "chevron.right")
                                .font(.system(size: 10, weight: .black))
                        }
                        .font(.mi(13, .heavy))
                        .foregroundStyle(Color.miMuted)
                        .fixedSize()
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle(scale: 0.96))
                    .accessibilityHint("Shows the whole chapter")
                }
                if !upcoming.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(upcoming.prefix(5), id: \.self) { word in
                            Text(word)
                                .font(.hanzi(17, .heavy))
                                .foregroundStyle(Color(hex: 0x8A4A00))
                                .padding(.horizontal, 10)
                                .frame(height: 32)
                                .background(Color.miOrangeSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                PrimaryButton(String(localized: "Start lesson")) {
                    activeLesson = lesson
                }
            } else {
                Text("You know all of HSK 1!")
                    .font(.mi(21, .black))
                    .foregroundStyle(Color.miInk)
                PrimaryButton(String(localized: "All chapters")) {
                    showPath = true
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: Color.miNavy.opacity(0.12), radius: 14, y: 8)
    }
}

private extension View {
    /// White capsule behind a badge of the top bar.
    func pill() -> some View {
        padding(.horizontal, 12)
            .frame(height: 36)
            .background(.white, in: Capsule())
    }
}

#Preview {
    LearnView().environmentObject(AppModel())
}
