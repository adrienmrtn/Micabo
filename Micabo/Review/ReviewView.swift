import SwiftUI

struct ReviewWord: Identifiable {
    let id: Int
    let hanzi: String
    let pinyin: String
    let meaning: String
    /// 1 (weak) to 4 (strong).
    let strength: Int
    var saved = false

    /// Placeholder list until spaced repetition data exists.
    static let samples = [
        ReviewWord(id: 0, hanzi: "碗", pinyin: "wǎn", meaning: "bowl", strength: 1, saved: true),
        ReviewWord(id: 1, hanzi: "米饭", pinyin: "mǐfàn", meaning: "rice", strength: 2),
        ReviewWord(id: 2, hanzi: "要", pinyin: "yào", meaning: "to want", strength: 3),
        ReviewWord(id: 3, hanzi: "茶", pinyin: "chá", meaning: "tea", strength: 4, saved: true),
        ReviewWord(id: 4, hanzi: "你好", pinyin: "nǐ hǎo", meaning: "hello", strength: 4)
    ]
}

/// Review tab: what is due today and the strength of every word.
struct ReviewView: View {
    enum Filter: String, CaseIterable {
        case all = "All words"
        case weak = "Weak"
        case saved = "Saved"
    }

    @EnvironmentObject private var model: AppModel
    @State private var filter: Filter = .all
    @State private var showReview = false

    private var words: [ReviewWord] {
        switch filter {
        case .all: return ReviewWord.samples
        case .weak: return ReviewWord.samples.filter { $0.strength <= 2 }
        case .saved: return ReviewWord.samples.filter(\.saved)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    dueCard
                        .appearUp(delay: 0.05)

                    HStack(spacing: 10) {
                        strengthTile(count: 12, label: "Weak", fill: .miRedSoft, ink: .miRedDeep)
                        strengthTile(count: 31, label: "Getting there", fill: .miYellowSoft, ink: .miYellowInk)
                        strengthTile(count: 43, label: "Strong", fill: .miGreenSoft, ink: .miGreenDeep)
                    }
                    .padding(.top, 14)
                    .appearUp(delay: 0.12)

                    HStack(spacing: 8) {
                        ForEach(Filter.allCases, id: \.self) { value in
                            filterChip(value)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.top, 20)

                    LazyVStack(spacing: 0) {
                        ForEach(words) { word in
                            wordRow(word)
                            Divider().overlay(Color.miLine)
                        }
                    }
                    .padding(.top, 8)
                    .animation(.miSmooth, value: filter)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Color.white)
            .navigationTitle("Review")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    StreakBadge(count: model.streak)
                }
            }
        }
        .fullScreenCover(isPresented: $showReview) {
            // Until spaced repetition is wired, a review replays the latest finished lesson.
            let lessons = ContentStore.shared.lessons
            if let lesson = lessons.last(where: { model.completedLessons.contains($0.id) }) ?? lessons.first {
                LessonFlowView(lesson: lesson)
            }
        }
    }

    private var dueCard: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Due today")
                    .font(.mi(12, .heavy))
                    .tracking(0.7)
                    .textCase(.uppercase)
                    .opacity(0.85)
                Text("18 words")
                    .font(.mi(24, .black))
                    .padding(.top, 4)
                Text("About 3 minutes")
                    .font(.mi(14, .bold))
                    .opacity(0.85)
                Button {
                    showReview = true
                } label: {
                    Text("Start review")
                        .font(.mi(15, .black))
                        .foregroundStyle(Color.miBlue)
                        .frame(width: 150, height: 44)
                        .background(.white, in: Capsule())
                }
                .buttonStyle(PressableStyle())
                .padding(.top, 14)
            }
            .foregroundStyle(.white)
            Spacer(minLength: 0)
            cardStack
        }
        .padding(18)
        .background(Color.miBlue, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var cardStack: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.white.opacity(0.3))
                .frame(width: 66, height: 82)
                .rotationEffect(.degrees(-10))
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.white.opacity(0.55))
                .frame(width: 66, height: 82)
                .rotationEffect(.degrees(6))
            VStack(spacing: 0) {
                Text("碗").font(.hanzi(36)).foregroundStyle(Color.miInk)
                Text("wǎn").font(.mi(12, .heavy)).foregroundStyle(Color.miBlue)
            }
            .frame(width: 66, height: 82)
            .background(.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .frame(width: 110, height: 104)
        .accessibilityHidden(true)
    }

    private func strengthTile(count: Int, label: String, fill: Color, ink: Color) -> some View {
        VStack(spacing: 0) {
            Text("\(count)").font(.mi(20, .black))
            Text(label).font(.mi(12, .heavy)).lineLimit(1).minimumScaleFactor(0.8)
        }
        .foregroundStyle(ink)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(fill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func filterChip(_ value: Filter) -> some View {
        let selected = filter == value
        return Button {
            Haptics.selection()
            withAnimation(.miSnappy) { filter = value }
        } label: {
            Text(value.rawValue)
                .font(.mi(13, .heavy))
                .foregroundStyle(selected ? Color.white : Color.miInk)
                .padding(.horizontal, 14)
                .frame(height: 34)
                .background(selected ? Color.miInk : Color.white, in: Capsule())
                .overlay { Capsule().strokeBorder(selected ? Color.clear : Color.miLine, lineWidth: 1) }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.95, haptic: false))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func wordRow(_ word: ReviewWord) -> some View {
        Button {
            Speaker.shared.say(word.hanzi)
        } label: {
            HStack(spacing: 12) {
                Text(word.hanzi)
                    .font(.hanzi(24))
                    .foregroundStyle(Color.miInk)
                    .frame(width: 56, alignment: .leading)
                VStack(alignment: .leading, spacing: 0) {
                    Text(word.pinyin)
                        .font(.mi(15, .heavy))
                        .foregroundStyle(Color.miInk)
                    Text(word.meaning)
                        .font(.mi(13, .semibold))
                        .foregroundStyle(Color.miMuted)
                }
                Spacer()
                StrengthBars(strength: word.strength)
            }
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .transition(.opacity)
        .accessibilityLabel("\(word.pinyin), \(word.meaning), strength \(word.strength) of 4")
    }
}

struct StrengthBars: View {
    let strength: Int

    private var color: Color {
        switch strength {
        case 1: return .miRed
        case 2: return .miYellow
        default: return .miGreen
        }
    }

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<4, id: \.self) { index in
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(index < strength ? color : Color.miTrack)
                    .frame(width: 10, height: 14)
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    ReviewView().environmentObject(AppModel())
}
