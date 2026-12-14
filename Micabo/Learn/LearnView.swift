import SwiftUI

/// Home tab: the course path for the current chapter. All content is placeholder.
struct LearnView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showLesson = false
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
        .fullScreenCover(isPresented: $showLesson) {
            LessonFlowView()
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

    private var levelProgress: some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                (Text("HSK 1").font(.mi(15, .black)).foregroundColor(.miInk)
                    + Text(" · Beginner").font(.mi(13, .bold)).foregroundColor(.miMuted))
                Spacer()
                Text("42%")
                    .font(.mi(13, .bold))
                    .foregroundStyle(Color.miMuted)
            }
            ProgressBar(value: 0.42, height: 8)
        }
    }

    private var chapterCard: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                (Text("Chapter 3 · ") + Text("第三章"))
                    .font(.mi(12, .heavy))
                    .tracking(0.7)
                    .foregroundStyle(Color.miBlue)
                Text("Ordering food")
                    .font(.mi(22, .black))
                    .foregroundStyle(Color.miInk)
                Text("2 of 6 lessons done")
                    .font(.mi(13, .semibold))
                    .foregroundStyle(Color.miMuted)
            }
            Spacer(minLength: 0)
            BowlIllustration()
                .frame(width: 92)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // MARK: Path

    private var coursePath: some View {
        VStack(alignment: .leading, spacing: 14) {
            pathRow(delay: 0.10) {
                doneNode
            } text: {
                nodeText("Menu words", hanzi: "米饭 · 面条 · 茶")
            }
            pathRow(delay: 0.16) {
                doneNode
            } text: {
                nodeText("Numbers 1–100", detail: "Vocabulary · 8 min")
            }

            HStack(alignment: .top, spacing: 14) {
                CurrentNode()
                    .padding(.top, 14)
                currentLessonCard
            }
            .appearUp(delay: 0.22)

            Button {
                Haptics.warning()
                withAnimation(.linear(duration: 0.4)) { lockedShakes += 1 }
            } label: {
                pathRow(delay: 0.28) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.miFaint)
                        .frame(width: 50, height: 50)
                        .background(Color.miFill, in: Circle())
                        .overlay { Circle().strokeBorder(Color.miLine, lineWidth: 2) }
                        .shake(trigger: lockedShakes)
                } text: {
                    nodeText("Tones at the table", detail: "Pronunciation · 6 min", locked: true)
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint("Locked. Finish the current lesson first.")

            Button {
                showCheckpoint = true
            } label: {
                pathRow(delay: 0.34) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.white)
                        .frame(width: 50, height: 50)
                        .background(Color.miYellow, in: Circle())
                } text: {
                    nodeText("Checkpoint", detail: "Unlock Chapter 4 · At the market")
                }
            }
            .buttonStyle(PressableStyle(scale: 0.98))
        }
        .background(alignment: .topLeading) {
            Capsule()
                .fill(Color.miTrack)
                .frame(width: 4)
                .padding(.vertical, 20)
                .padding(.leading, 23)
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

    private var currentLessonCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Lesson 3 · Dialogue")
                .font(.mi(12, .heavy))
                .tracking(0.7)
                .textCase(.uppercase)
                .opacity(0.85)
            Text("我要一碗面")
                .font(.hanzi(24))
                .padding(.top, 6)
            Text("Wǒ yào yì wǎn miàn")
                .font(.mi(14, .bold))
                .padding(.top, 2)
            Text("I'd like a bowl of noodles")
                .font(.mi(13, .semibold))
                .opacity(0.85)
                .padding(.top, 2)
            Button {
                showLesson = true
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
