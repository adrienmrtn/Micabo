import SwiftUI

/// Home tab: the course path for the current chapter, driven by `ContentStore` and saved progress.
struct LearnView: View {
    @EnvironmentObject private var model: AppModel
    @State private var activeLesson: Lesson?
    @State private var showCheckpoint = false
    @State private var showPaywall = false
    @State private var lockedShakes = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    levelProgress
                        .padding(.top, 8)
                    chapterCard
                        .padding(.top, 14)
                        .appearUp(delay: 0.05)
                    coursePath
                        .padding(.top, 22)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Color.white)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    languageMenu
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    StreakBadge(count: model.streak)
                    HStack(spacing: 4) {
                        Image(systemName: "diamond.fill").foregroundStyle(Color.miBlue)
                        Text("\(model.gems)")
                            .font(.mi(15, .heavy))
                            .foregroundStyle(Color.miInk)
                            .contentTransition(.numericText())
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(model.gems) points")
                    Button {
                        showPaywall = true
                    } label: {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.miYellowDark)
                            .frame(width: 34, height: 34)
                            .background(Color.miYellowSoft, in: Circle())
                    }
                    .buttonStyle(PressableStyle(scale: 0.9))
                    .accessibilityLabel("Micabo Premium")
                }
            }
        }
        .fullScreenCover(item: $activeLesson) { lesson in
            LessonFlowView(lesson: lesson)
        }
        .fullScreenCover(isPresented: $showCheckpoint) {
            CheckpointView()
        }
        .fullScreenCover(isPresented: $showPaywall) {
            PaywallView { showPaywall = false }
        }
    }

    // MARK: Header

    private var languageMenu: some View {
        Menu {
            Section("Course") {
                Label("Chinese", systemImage: "checkmark")
            }
            Section {
                Text("More languages soon")
            }
        } label: {
            HStack(spacing: 8) {
                Text("中")
                    .font(.hanzi(14))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(Color.miRed, in: Circle())
                Text("Chinese")
                    .font(.mi(14, .heavy))
                    .foregroundStyle(Color.miInk)
                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(Color.miMuted)
            }
            .padding(.leading, 6)
            .padding(.trailing, 12)
            .frame(height: 40)
            .background(.white, in: Capsule())
            .overlay { Capsule().strokeBorder(Color.miLine, lineWidth: 1) }
        }
        .accessibilityLabel("Course: Chinese")
    }

    // MARK: Progress

    private var chapter: Chapter? {
        ContentStore.shared.chapters.first { chapter in
            chapter.lessons.contains { !model.completedLessons.contains($0.id) }
        } ?? ContentStore.shared.chapters.last
    }

    private var lessons: [Lesson] {
        chapter?.lessons ?? []
    }

    private var doneCount: Int {
        lessons.filter { model.completedLessons.contains($0.id) }.count
    }

    private var currentLesson: Lesson? {
        lessons.first { !model.completedLessons.contains($0.id) }
    }

    private var levelFraction: Double {
        min(1, Double(model.learnedWords.count) / Double(ContentStore.levelWordCount))
    }

    private var levelProgress: some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                (Text("HSK 1").font(.mi(15, .black)).foregroundColor(.miInk)
                    + Text(" · Beginner").font(.mi(13, .bold)).foregroundColor(.miMuted))
                Spacer()
                Text("\(model.learnedWords.count) of \(ContentStore.levelWordCount) words")
                    .font(.mi(13, .bold))
                    .foregroundStyle(Color.miMuted)
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
            ProgressBar(value: levelFraction, height: 8)
        }
    }

    private var chapterCard: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                (Text("Chapter \(chapter?.number ?? 1) · ") + Text(chapter?.hanzi ?? ""))
                    .font(.mi(12, .heavy))
                    .tracking(0.7)
                    .foregroundStyle(Color.miBlue)
                Text(chapter?.title ?? "")
                    .font(.mi(22, .black))
                    .foregroundStyle(Color.miInk)
                Text("\(doneCount) of \(lessons.count) lessons done")
                    .font(.mi(13, .semibold))
                    .foregroundStyle(Color.miMuted)
                    .contentTransition(.numericText())
            }
            Spacer(minLength: 0)
            Mika(mood: doneCount == lessons.count && !lessons.isEmpty ? .bravo : .happy, width: 84)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // MARK: Path

    private var coursePath: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(Array(lessons.enumerated()), id: \.element.id) { index, lesson in
                lessonRow(lesson, index: index)
            }

            Button {
                if currentLesson == nil {
                    showCheckpoint = true
                } else {
                    Haptics.warning()
                    withAnimation(.linear(duration: 0.4)) { lockedShakes += 1 }
                }
            } label: {
                pathRow(delay: 0.1 + Double(lessons.count) * 0.06) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(currentLesson == nil ? Color.white : Color.miFaint)
                        .frame(width: 50, height: 50)
                        .background(currentLesson == nil ? Color.miYellow : Color.miFill, in: Circle())
                } text: {
                    nodeText(
                        "Checkpoint",
                        detail: currentLesson == nil ? "Test what you learned in this chapter" : "Finish the \(lessons.count) lessons to unlock",
                        locked: currentLesson != nil
                    )
                }
            }
            .buttonStyle(PressableStyle(scale: 0.98, haptic: false))
        }
        .background(alignment: .topLeading) {
            Capsule()
                .fill(Color.miTrack)
                .frame(width: 4)
                .padding(.vertical, 20)
                .padding(.leading, 23)
        }
    }

    private func wordList(_ lesson: Lesson) -> String {
        lesson.items.map { $0.hanzi }.joined(separator: " · ")
    }

    @ViewBuilder
    private func lessonRow(_ lesson: Lesson, index: Int) -> some View {
        let delay = 0.1 + Double(index) * 0.06
        if model.completedLessons.contains(lesson.id) {
            Button {
                activeLesson = lesson
            } label: {
                pathRow(delay: delay) {
                    doneNode
                } text: {
                    nodeText(lesson.title, hanzi: wordList(lesson))
                }
            }
            .buttonStyle(PressableStyle(scale: 0.98))
            .accessibilityHint("Done. Tap to practise again.")
        } else if lesson.id == currentLesson?.id {
            HStack(alignment: .top, spacing: 14) {
                CurrentNode()
                    .padding(.top, 14)
                currentLessonCard(lesson, number: index + 1)
            }
            .appearUp(delay: delay)
        } else {
            Button {
                Haptics.warning()
                withAnimation(.linear(duration: 0.4)) { lockedShakes += 1 }
            } label: {
                pathRow(delay: delay) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.miFaint)
                        .frame(width: 50, height: 50)
                        .background(Color.miFill, in: Circle())
                        .overlay { Circle().strokeBorder(Color.miLine, lineWidth: 2) }
                        .shake(trigger: lockedShakes)
                } text: {
                    nodeText(lesson.title, detail: "\(lesson.items.count) new \(lesson.isCharacters ? "characters" : "phrases")", locked: true)
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint("Locked. Finish the current lesson first.")
        }
    }

    private var doneNode: some View {
        Image(systemName: "checkmark")
            .font(.system(size: 18, weight: .black))
            .foregroundStyle(.white)
            .frame(width: 50, height: 50)
            .background(Color.miGreen, in: Circle())
    }

    private func pathRow<Node: View, Detail: View>(
        delay: Double,
        @ViewBuilder node: () -> Node,
        @ViewBuilder text: () -> Detail
    ) -> some View {
        HStack(spacing: 14) {
            node()
            text()
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .appearUp(delay: delay)
        .accessibilityElement(children: .combine)
    }

    private func nodeText(_ title: String, detail: String? = nil, hanzi: String? = nil, locked: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.mi(16, .heavy))
                .foregroundStyle(locked ? Color.miMuted : Color.miInk)
            if let detail {
                Text(detail)
                    .font(.mi(13, .semibold))
                    .foregroundStyle(locked ? Color.miMuted2 : Color.miMuted)
            }
            if let hanzi {
                Text(hanzi)
                    .font(.hanzi(13, .medium))
                    .foregroundStyle(Color.miMuted)
            }
        }
        .multilineTextAlignment(.leading)
    }

    private func currentLessonCard(_ lesson: Lesson, number: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Lesson \(number) · \(lesson.title)")
                .font(.mi(12, .heavy))
                .tracking(0.7)
                .textCase(.uppercase)
                .opacity(0.85)
            if let sentence = lesson.sentences.first {
                Text(sentence.hanzi)
                    .font(.hanzi(24))
                    .padding(.top, 6)
                Text(sentence.pinyin)
                    .font(.mi(14, .bold))
                    .padding(.top, 2)
                Text(sentence.meaning)
                    .font(.mi(13, .semibold))
                    .opacity(0.85)
                    .padding(.top, 2)
            }
            Button {
                activeLesson = lesson
            } label: {
                Text("Start lesson")
                    .font(.mi(16, .black))
                    .foregroundStyle(Color.miBlue)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(.white, in: Capsule())
            }
            .buttonStyle(PressableStyle())
            .padding(.top, 14)
        }
        .foregroundStyle(.white)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.miBlue, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: Color.miBlue.opacity(0.25), radius: 14, y: 8)
    }
}

/// The "you are here" marker, with a soft breathing ring.
private struct CurrentNode: View {
    @State private var breathing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.miBlue.opacity(0.18))
                .frame(width: 50, height: 50)
                .scaleEffect(breathing ? 1.35 : 1)
                .opacity(breathing ? 0 : 1)
            Circle()
                .fill(Color.white)
                .frame(width: 50, height: 50)
            Circle()
                .strokeBorder(Color.miBlue, lineWidth: 4)
                .frame(width: 50, height: 50)
            Circle()
                .fill(Color.miBlue)
                .frame(width: 26, height: 26)
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 1.6).repeatForever(autoreverses: false)) {
                breathing = true
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    LearnView().environmentObject(AppModel())
}
