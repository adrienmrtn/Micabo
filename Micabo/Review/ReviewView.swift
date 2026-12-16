import SwiftUI

/// Review tab: what is due today and the strength of every word.
struct ReviewView: View {
    enum Filter: String, CaseIterable {
        case all = "All words"
        case weak = "Weak"
        case saved = "Saved"
    }

    @EnvironmentObject private var model: AppModel
    @State private var filter: Filter = .all
    @State private var session: ReviewSession?

    /// The items of one review run, frozen when it starts.
    private struct ReviewSession: Identifiable {
        let id = UUID()
        let items: [Word]
        let learned: [Word]
    }

    private var learned: [Word] { model.learnedItems }

    private var words: [Word] {
        switch filter {
        case .all: return learned
        case .weak: return learned.filter { model.strength(of: $0.hanzi) <= 2 }
        case .saved: return learned.filter { model.saved.contains($0.hanzi) }
        }
    }

    private func count(_ range: ClosedRange<Int>) -> Int {
        learned.filter { range.contains(model.strength(of: $0.hanzi)) }.count
    }

    private var emptyMessage: String {
        if learned.isEmpty { return String(localized: "Finish your first lesson and its words will appear here.") }
        switch filter {
        case .all: return ""
        case .weak: return String(localized: "No weak words right now.")
        case .saved: return String(localized: "Tap the bookmark on a word to save it.")
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    dueCard
                        .appearUp(delay: 0.05)

                    HStack(spacing: 10) {
                        strengthTile(count: count(1...1), label: String(localized: "Weak"), fill: .miRedSoft, ink: .miRedDeep)
                        strengthTile(count: count(2...3), label: String(localized: "Getting there"), fill: .miYellowSoft, ink: .miYellowInk)
                        strengthTile(count: count(4...4), label: String(localized: "Strong"), fill: .miGreenSoft, ink: .miGreenDeep)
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
                        if words.isEmpty {
                            Text(emptyMessage)
                                .font(.mi(14, .bold))
                                .foregroundStyle(Color.miMuted)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 32)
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
        .fullScreenCover(item: $session) { session in
            LessonFlowView(review: session.items, learned: session.learned)
        }
    }

    private var due: [Word] { model.dueItems }

    private var dueTitle: String {
        if learned.isEmpty { return String(localized: "Nothing yet") }
        if due.isEmpty { return String(localized: "All caught up") }
        return due.count == 1 ? String(localized: "1 item") : String(localized: "\(due.count) items")
    }

    private var dueDetail: String {
        if learned.isEmpty { return String(localized: "Finish a lesson first") }
        if due.isEmpty { return String(localized: "Come back tomorrow, or practise now") }
        let minutes = max(1, Int((Double(min(due.count, 12)) * 20 / 60).rounded()))
        return String(localized: "About \(minutes) min")
    }

    private var dueCard: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Due today")
                    .font(.mi(12, .heavy))
                    .tracking(0.7)
                    .textCase(.uppercase)
                    .opacity(0.85)
                Text(dueTitle)
                    .font(.mi(24, .black))
                    .padding(.top, 4)
                Text(dueDetail)
                    .font(.mi(14, .bold))
                    .opacity(0.85)
                Button {
                    session = ReviewSession(items: model.reviewQueue, learned: learned)
                } label: {
                    Text(due.isEmpty ? "Practise anyway" : "Start review")
                        .font(.mi(15, .black))
                        .foregroundStyle(Color.miBlue)
                        .frame(width: 150, height: 44)
                        .background(.white, in: Capsule())
                }
                .buttonStyle(PressableStyle())
                .disabled(learned.isEmpty)
                .opacity(learned.isEmpty ? 0.5 : 1)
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
                Text(String((due.first ?? learned.last)?.hanzi.prefix(1) ?? "好"))
                    .font(.hanzi(36))
                    .foregroundStyle(Color.miInk)
                Text(due.isEmpty ? "✓" : "\(due.count)")
                    .font(.mi(12, .heavy))
                    .foregroundStyle(Color.miBlue)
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
            Text(LocalizedStringKey(value.rawValue))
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

    private func wordRow(_ word: Word) -> some View {
        let strength = model.strength(of: word.hanzi)
        let isSaved = model.saved.contains(word.hanzi)
        return HStack(spacing: 4) {
            Button {
                Speaker.shared.say(word.hanzi)
            } label: {
                HStack(spacing: 12) {
                    Text(word.hanzi)
                        .font(.hanzi(word.hanzi.count > 3 ? 17 : 24))
                        .foregroundStyle(Color.miInk)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                        .frame(width: 96, alignment: .leading)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(word.pinyin)
                            .font(.mi(15, .heavy))
                            .foregroundStyle(Color.miInk)
                        Text(word.meaning)
                            .font(.mi(13, .semibold))
                            .foregroundStyle(Color.miMuted)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 4)
                    StrengthBars(strength: strength)
                }
                .frame(minHeight: 56)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.98))
            .accessibilityLabel("\(word.pinyin), \(word.meaning), strength \(strength) of 4")

            Button {
                Haptics.selection()
                if isSaved {
                    model.saved.remove(word.hanzi)
                } else {
                    model.saved.insert(word.hanzi)
                }
            } label: {
                Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(isSaved ? Color.miBlue : Color.miFaint)
                    .frame(width: 40, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.9, haptic: false))
            .accessibilityLabel(isSaved ? "Remove from saved" : "Save word")
        }
        .transition(.opacity)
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
