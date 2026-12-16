import SwiftUI

/// Home tab: the course path for the current chapter, driven by `ContentStore` and saved progress.
struct LearnView: View {
    @EnvironmentObject private var model: AppModel
    @State private var activeLesson: Lesson?
    @State private var showCheckpoint = false
    @State private var showPaywall = false
    @State private var lockedShakes = 0
    /// A finished chapter picked for replay. `nil` follows the learner's progress.
    @State private var browsedChapterID: String?
    @State private var showChapters = false
    @State private var storyChapter: Chapter?
    @State private var noteChapter: Chapter?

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
                        .id(chapter?.id)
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
                    if !model.isPremium {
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
        }
        .fullScreenCover(item: $activeLesson) { lesson in
            LessonFlowView(lesson: lesson)
        }
        .sheet(isPresented: $showChapters) {
            ChapterList(
                chapters: ContentStore.shared.chapters,
                completed: model.completedLessons,
                shownID: chapter?.id,
                currentID: progressChapter?.id
            ) { picked in
                browsedChapterID = picked.id == progressChapter?.id ? nil : picked.id
                showChapters = false
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $showCheckpoint) {
            if let chapter {
                LessonFlowView(checkpoint: chapter)
            }
        }
        .fullScreenCover(item: $storyChapter) { chapter in
            if let story = chapter.story {
                StoryView(chapter: chapter, story: story)
            }
        }
        .sheet(item: $noteChapter) { chapter in
            if let note = chapter.note {
                CultureNoteView(chapter: chapter, note: note)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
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

    /// The chapter the learner is working through: the first one with a lesson left.
    private var progressChapter: Chapter? {
        ContentStore.shared.chapters.first { chapter in
            chapter.lessons.contains { !model.completedLessons.contains($0.id) }
        } ?? ContentStore.shared.chapters.last
    }

    /// The chapter on screen: the one picked for replay, else the one in progress.
    private var chapter: Chapter? {
        if let id = browsedChapterID,
           let picked = ContentStore.shared.chapters.first(where: { $0.id == id }) {
            return picked
        }
        return progressChapter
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
        min(1, Double(levelWordsMet) / Double(ContentStore.levelWordCount))
    }

    private var levelWordsMet: Int {
        ContentStore.shared.levelWordsMet(in: model.completedLessons)
    }

    private var levelProgress: some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                (Text("HSK 1").font(.mi(15, .black)).foregroundColor(.miInk)
                    + Text(" · Beginner").font(.mi(13, .bold)).foregroundColor(.miMuted))
                Spacer()
                Text("\(levelWordsMet) of \(ContentStore.levelWordCount) words")
                    .font(.mi(13, .bold))
                    .foregroundStyle(Color.miMuted)
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
            ProgressBar(value: levelFraction, height: 8)
        }
    }

    private var chapterCard: some View {
        Button {
            showChapters = true
        } label: {
            chapterCardLabel
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .accessibilityHint("Shows all chapters")
    }

    private var chapterCardLabel: some View {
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
                HStack(spacing: 4) {
                    Text("All chapters")
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .black))
                }
                .font(.mi(13, .heavy))
                .foregroundStyle(Color.miBlue)
                .padding(.top, 4)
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
                if index == noteIndex, let chapter, let note = chapter.note {
                    noteRow(note, chapter: chapter, delay: 0.13 + Double(index) * 0.06)
                }
            }

            if let chapter, let story = chapter.story {
                storyRow(story, chapter: chapter, delay: 0.1 + Double(lessons.count) * 0.06)
            }

            Button {
                if currentLesson == nil {
                    showCheckpoint = true
                } else {
                    Haptics.warning()
                    withAnimation(.linear(duration: 0.4)) { lockedShakes += 1 }
                }
            } label: {
                pathRow(delay: 0.16 + Double(lessons.count) * 0.06) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(currentLesson == nil ? Color.white : Color.miFaint)
                        .frame(width: 50, height: 50)
                        .background(currentLesson == nil ? Color.miYellow : Color.miFill, in: Circle())
                } text: {
                    nodeText(
                        String(localized: "Checkpoint"),
                        detail: checkpointDetail,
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

    /// The culture note sits after the second lesson (or the last one in a short chapter).
    private var noteIndex: Int {
        min(1, lessons.count - 1)
    }

    private func lockedTap() {
        Haptics.warning()
        withAnimation(.linear(duration: 0.4)) { lockedShakes += 1 }
    }

    private func noteRow(_ note: CultureNote, chapter: Chapter, delay: Double) -> some View {
        let open = doneCount > noteIndex
        let read = model.notesRead.contains(chapter.id)
        return Button {
            if open {
                noteChapter = chapter
            } else {
                lockedTap()
            }
        } label: {
            pathRow(delay: delay) {
                Image(systemName: read ? "checkmark" : "lightbulb.fill")
                    .font(.system(size: 18, weight: .black))
                    .foregroundStyle(open ? Color.white : Color.miFaint)
                    .frame(width: 50, height: 50)
                    .background(open ? (read ? Color.miGreen : Color.miOrange) : Color.miFill, in: Circle())
            } text: {
                nodeText(
                    String(localized: "Mika’s note · \(note.title)"),
                    detail: open ? String(localized: "A short read, nothing to answer") : String(localized: "Opens after lesson \(noteIndex + 1)"),
                    locked: !open
                )
            }
        }
        .buttonStyle(PressableStyle(scale: 0.98, haptic: open))
    }

    private func storyRow(_ story: Story, chapter: Chapter, delay: Double) -> some View {
        let open = currentLesson == nil
        let read = model.storiesRead.contains(chapter.id)
        return Button {
            if open {
                storyChapter = chapter
            } else {
                lockedTap()
            }
        } label: {
            pathRow(delay: delay) {
                Image(systemName: read ? "checkmark" : "book.fill")
                    .font(.system(size: 18, weight: .black))
                    .foregroundStyle(open ? Color.white : Color.miFaint)
                    .frame(width: 50, height: 50)
                    .background(open ? (read ? Color.miGreen : Color.miBlue) : Color.miFill, in: Circle())
            } text: {
                nodeText(
                    String(localized: "Story · \(story.title)"),
                    detail: open
                        ? (read ? String(localized: "Read · tap to read again") : String(localized: "\(story.lines.count) sentences with everything from this chapter"))
                        : String(localized: "Finish the \(lessons.count) lessons to unlock"),
                    locked: !open
                )
            }
        }
        .buttonStyle(PressableStyle(scale: 0.98, haptic: open))
    }

    private var checkpointDetail: String {
        if currentLesson != nil { return String(localized: "Finish the \(lessons.count) lessons to unlock") }
        if let id = chapter?.id, let best = model.checkpoints[id] { return String(localized: "Best score \(best)% · tap to retake") }
        return String(localized: "Test what you learned in this chapter")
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
                    nodeText(lesson.title, detail: lesson.isCharacters ? String(localized: "\(lesson.items.count) new characters") : String(localized: "\(lesson.items.count) new phrases"), locked: true)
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

/// Every chapter of the course: finished ones can be replayed, later ones are locked.
private struct ChapterList: View {
    let chapters: [Chapter]
    let completed: Set<String>
    let shownID: String?
    let currentID: String?
    let onPick: (Chapter) -> Void

    private func done(_ chapter: Chapter) -> Int {
        chapter.lessons.filter { completed.contains($0.id) }.count
    }

    private func isOpen(_ chapter: Chapter) -> Bool {
        chapter.id == currentID || done(chapter) > 0
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(chapters) { chapter in
                        row(chapter)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .background(Color.white)
            .navigationTitle("Chapters")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func row(_ chapter: Chapter) -> some View {
        let finished = done(chapter) == chapter.lessons.count && !chapter.lessons.isEmpty
        let open = isOpen(chapter)
        let shown = chapter.id == shownID
        return Button {
            if open {
                Haptics.selection()
                onPick(chapter)
            } else {
                Haptics.warning()
            }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(finished ? Color.miGreen : (open ? Color.miBlue : Color.miFill))
                    if finished {
                        Image(systemName: "checkmark")
                            .font(.system(size: 16, weight: .black))
                            .foregroundStyle(.white)
                    } else if open {
                        Text("\(chapter.number)")
                            .font(.mi(16, .black))
                            .foregroundStyle(.white)
                    } else {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.miFaint)
                    }
                }
                .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: 2) {
                    Text(chapter.title)
                        .font(.mi(16, .heavy))
                        .foregroundStyle(open ? Color.miInk : Color.miMuted)
                    Text(open
                         ? "Chapter \(chapter.number) · \(done(chapter)) of \(chapter.lessons.count) lessons"
                         : "Chapter \(chapter.number) · locked")
                        .font(.mi(13, .semibold))
                        .foregroundStyle(Color.miMuted)
                }
                Spacer(minLength: 0)
                if finished {
                    Text("Replay")
                        .font(.mi(13, .black))
                        .foregroundStyle(Color.miBlue)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(shown ? Color.miBlueSoft : .white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(shown ? Color.miBlue : Color.miLine, lineWidth: 2)
            }
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.98, haptic: false))
        .accessibilityElement(children: .combine)
        .accessibilityHint(open ? "Opens this chapter" : "Locked. Finish the earlier chapters first.")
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
