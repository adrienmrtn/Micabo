import SwiftUI

/// One answer in a question step.
struct Choice {
    let icon: OptionRow.Icon
    let title: String
    var subtitle: String? = nil
    var badge: String? = nil
}

/// A vertical list of options bound to a single optional selection.
private struct SingleChoiceList: View {
    let choices: [Choice]
    @Binding var selection: Int?

    var body: some View {
        VStack(spacing: 10) {
            ForEach(choices.indices, id: \.self) { index in
                let choice = choices[index]
                OptionRow(
                    icon: choice.icon,
                    title: choice.title,
                    subtitle: choice.subtitle,
                    badge: choice.badge,
                    selected: selection == index
                ) {
                    selection = index
                }
            }
        }
    }
}

/// A vertical list of options where several can be picked.
private struct MultiChoiceList: View {
    let choices: [Choice]
    @Binding var selection: Set<Int>

    var body: some View {
        VStack(spacing: 8) {
            ForEach(choices.indices, id: \.self) { index in
                let choice = choices[index]
                OptionRow(
                    icon: choice.icon,
                    title: choice.title,
                    subtitle: choice.subtitle,
                    selected: selection.contains(index),
                    indicator: .checkbox
                ) {
                    if selection.contains(index) {
                        selection.remove(index)
                    } else {
                        selection.insert(index)
                    }
                }
            }
        }
    }
}

// MARK: - 5 · Name

struct NameStep: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var flow: OnboardingState
    @FocusState private var focused: Bool

    private var isValid: Bool {
        !model.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        OnboardingPage(
            title: String(localized: "What should we call you?"),
            subtitle: String(localized: "We’ll use it to personalise your plan.")
        ) {
            VStack(alignment: .leading, spacing: 8) {
                Text("First name")
                    .font(.mi(13, .heavy))
                    .foregroundStyle(Color.miInk2)
                TextField("Alex", text: $model.name)
                    .font(.mi(20, .heavy))
                    .foregroundStyle(Color.miInk)
                    .textContentType(.givenName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.continue)
                    .focused($focused)
                    .onSubmit(advance)
                    .padding(.horizontal, 18)
                    .frame(height: 60)
                    .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(focused ? Color.miBlue : Color.miLine, lineWidth: 3)
                    }
                    .animation(.easeOut(duration: 0.2), value: focused)
            }
        } footer: {
            PrimaryButton(String(localized: "Continue"), action: advance)
                .disabled(!isValid)
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { focused = true }
        }
    }

    private func advance() {
        guard isValid else { return }
        focused = false
        flow.next()
    }
}

// MARK: - 6 · Reasons

struct ReasonsStep: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var flow: OnboardingState

    private let choices = [
        Choice(icon: .symbol("paperplane"), title: String(localized: "Travel")),
        Choice(icon: .symbol("briefcase"), title: String(localized: "Work")),
        Choice(icon: .symbol("person.2"), title: String(localized: "Family & friends")),
        Choice(icon: .symbol("music.note"), title: String(localized: "Culture"), subtitle: String(localized: "Food, films, music")),
        Choice(icon: .symbol("doc.badge.plus"), title: String(localized: "HSK exam")),
        Choice(icon: .symbol("sparkle"), title: String(localized: "Just curious"))
    ]

    var body: some View {
        OnboardingPage(
            title: String(localized: "Why are you learning Chinese, \(model.displayName)?"),
            subtitle: String(localized: "Pick as many as you like.")
        ) {
            MultiChoiceList(choices: choices, selection: $flow.reasons)
        } footer: {
            PrimaryButton(String(localized: "Continue")) { flow.next() }
                .disabled(flow.reasons.isEmpty)
        }
    }
}

// MARK: - 7 · Languages spoken

struct LanguagesStep: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var flow: OnboardingState

    private let options: [(number: String, label: String)] = [
        ("1", String(localized: "Just one")), ("2", String(localized: "Two")), ("3", String(localized: "Three")), ("4+", String(localized: "Four or more"))
    ]

    var body: some View {
        OnboardingPage(
            title: String(localized: "How many languages do you speak?"),
            subtitle: String(localized: "Including your first language.")
        ) {
            VStack(spacing: 20) {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                    ForEach(options.indices, id: \.self) { index in
                        numberCard(index)
                    }
                }
                if let selected = flow.languages {
                    Callout(selected == 0
                        ? String(localized: "Great, \(model.displayName). Chinese will be your first new language, and we’ll go step by step.")
                        : String(localized: "Nice, \(model.displayName). You already know what it takes to learn a new language."))
                        .transition(.opacity.combined(with: .offset(y: 10)))
                }
            }
            .animation(.miSmooth, value: flow.languages)
        } footer: {
            PrimaryButton(String(localized: "Continue")) { flow.next() }
                .disabled(flow.languages == nil)
        }
    }

    private func numberCard(_ index: Int) -> some View {
        let selected = flow.languages == index
        return Button {
            Haptics.selection()
            flow.languages = index
        } label: {
            VStack(spacing: 2) {
                Text(options[index].number)
                    .font(.mi(34, .black))
                    .foregroundStyle(selected ? Color.miBlue : Color.miInk)
                Text(options[index].label)
                    .font(.mi(13, .heavy))
                    .foregroundStyle(Color.miMuted)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 104)
            .background(selected ? Color.miBlueSoft : .white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(selected ? Color.miBlue : Color.miLine, lineWidth: selected ? 3 : 2)
            }
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.97, haptic: false))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - 8 · Tried before

struct TriedStep: View {
    @EnvironmentObject private var flow: OnboardingState

    private let choices = [
        Choice(icon: .symbol("pause.fill"), title: String(localized: "Yes, but I stopped")),
        Choice(icon: .symbol("checkmark.circle"), title: String(localized: "Yes, and I speak it now")),
        Choice(icon: .symbol("leaf"), title: String(localized: "No, Chinese is my first"))
    ]

    var body: some View {
        OnboardingPage(title: String(localized: "Have you tried learning a language before?")) {
            SingleChoiceList(choices: choices, selection: $flow.tried)
                .onChange(of: flow.tried) { _, _ in flow.blockers = [] }
        } footer: {
            PrimaryButton(String(localized: "Continue")) { flow.next() }
                .disabled(flow.tried == nil)
        }
    }
}

// MARK: - 9 · What got in the way

/// The page after "Have you tried learning a language before?" asks a different question for
/// each answer. The four choices keep the same themes in the same order (time, memory,
/// difficulty, boredom), so Mika's reply on the next page fits whichever was picked.
enum BlockerWording {
    static func title(tried: Int?) -> String {
        switch tried {
        case 1: return String(localized: "What was the hardest part?")
        case 2: return String(localized: "What worries you most about Chinese?")
        default: return String(localized: "What got in the way?")
        }
    }

    static func subtitle(tried: Int?) -> String {
        switch tried {
        case 1: return String(localized: "Even when it worked. We’ll plan around it.")
        default: return String(localized: "Be honest. We’ll plan around it.")
        }
    }

    static func choices(tried: Int?) -> [String] {
        switch tried {
        case 1:
            return [
                String(localized: "Finding the time"),
                String(localized: "Remembering the words"),
                String(localized: "The difficult parts"),
                String(localized: "Staying motivated")
            ]
        case 2:
            return [
                String(localized: "Finding the time"),
                String(localized: "Forgetting what I learn"),
                String(localized: "It looks too hard"),
                String(localized: "Getting bored")
            ]
        default:
            return [
                String(localized: "No time"),
                String(localized: "I forgot everything"),
                String(localized: "It felt too hard"),
                String(localized: "I got bored")
            ]
        }
    }

    static func callout(tried: Int?) -> String {
        switch tried {
        case 1: return String(localized: "Good to know. Your plan will lean on what already works for you.")
        case 2: return String(localized: "Almost everyone starts with that worry. Your plan is built around it.")
        default: return String(localized: "That’s normal. Micabo brings words back right before you forget them.")
        }
    }
}

struct BlockersStep: View {
    @EnvironmentObject private var flow: OnboardingState

    private static let icons = ["clock", "arrow.clockwise", "mountain.2", "moon"]

    private var choices: [Choice] {
        zip(Self.icons, BlockerWording.choices(tried: flow.tried)).map { icon, title in
            Choice(icon: .symbol(icon), title: title)
        }
    }

    var body: some View {
        OnboardingPage(
            title: BlockerWording.title(tried: flow.tried),
            subtitle: BlockerWording.subtitle(tried: flow.tried)
        ) {
            VStack(spacing: 20) {
                MultiChoiceList(choices: choices, selection: $flow.blockers)
                if !flow.blockers.isEmpty {
                    Callout(BlockerWording.callout(tried: flow.tried))
                        .transition(.opacity.combined(with: .offset(y: 10)))
                }
            }
            .animation(.miSmooth, value: flow.blockers.isEmpty)
        } footer: {
            PrimaryButton(String(localized: "Continue")) { flow.next() }
                .disabled(flow.blockers.isEmpty)
        }
    }
}

// MARK: - 10 · Level

struct LevelStep: View {
    @EnvironmentObject private var flow: OnboardingState

    private let choices = [
        Choice(icon: .level(1), title: String(localized: "Brand new"), subtitle: String(localized: "Starting from zero")),
        Choice(icon: .level(2), title: String(localized: "I know a few words"), subtitle: "nǐ hǎo, xièxie…"),
        Choice(icon: .level(3), title: String(localized: "I can have simple chats")),
        Choice(icon: .level(4), title: String(localized: "HSK 2 or above"), subtitle: String(localized: "We’ll suggest a quick placement test"))
    ]

    var body: some View {
        OnboardingPage(title: String(localized: "How much Chinese do you know?")) {
            SingleChoiceList(choices: choices, selection: $flow.level)
        } footer: {
            PrimaryButton(String(localized: "Continue")) { flow.next() }
                .disabled(flow.level == nil)
        }
    }
}

// MARK: - 11 · Priority

struct PriorityStep: View {
    @EnvironmentObject private var flow: OnboardingState

    private let choices = [
        Choice(icon: .symbol("mic"), title: String(localized: "Speaking"), subtitle: String(localized: "Pronunciation and tones")),
        Choice(icon: .symbol("pencil"), title: String(localized: "Reading & writing"), subtitle: String(localized: "Recognise and trace characters")),
        Choice(icon: .symbol("headphones"), title: String(localized: "Understanding"), subtitle: String(localized: "Follow real conversations"))
    ]

    private let reactions = [
        String(localized: "Great choice. Every lesson will have you say the words out loud, tone by tone."),
        String(localized: "Great choice. Writing helps characters stick, so every lesson will include tracing."),
        String(localized: "Great choice. Every lesson will start with real, natural audio.")
    ]

    var body: some View {
        OnboardingPage(
            title: String(localized: "What matters most to you?"),
            subtitle: String(localized: "We’ll shape your lessons around it.")
        ) {
            VStack(spacing: 20) {
                SingleChoiceList(choices: choices, selection: $flow.priority)
                if let priority = flow.priority {
                    Callout(reactions[priority])
                        .id(priority)
                        .transition(.opacity.combined(with: .offset(y: 10)))
                }
            }
            .animation(.miSmooth, value: flow.priority)
        } footer: {
            PrimaryButton(String(localized: "Continue")) { flow.next() }
                .disabled(flow.priority == nil)
        }
    }
}

// MARK: - 12 · Daily pace

struct PaceStep: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var flow: OnboardingState

    private let paces: [(minutes: Int, title: String, detail: String, badge: String?)] = [
        (5, String(localized: "Casual"), String(localized: "1 short lesson"), nil),
        (10, String(localized: "Regular"), String(localized: "1 lesson + reviews"), String(localized: "Best start")),
        (15, String(localized: "Serious"), String(localized: "2 lessons + reviews"), nil),
        (20, String(localized: "Intense"), String(localized: "3 lessons + reviews"), nil)
    ]

    var body: some View {
        OnboardingPage(
            title: String(localized: "How much time per day?"),
            subtitle: String(localized: "You can change this anytime.")
        ) {
            VStack(spacing: 10) {
                ForEach(paces.indices, id: \.self) { index in
                    let pace = paces[index]
                    OptionRow(
                        icon: .text("\(pace.minutes)"),
                        title: String(localized: "\(pace.title) · \(pace.minutes) min"),
                        subtitle: pace.detail,
                        badge: pace.badge,
                        selected: model.dailyMinutes == pace.minutes
                    ) {
                        model.dailyMinutes = pace.minutes
                    }
                }
            }
        } footer: {
            PrimaryButton(String(localized: "Continue")) { flow.next() }
        }
    }
}
