import SwiftUI

// MARK: - Scaffold

/// A centred pause in the onboarding: Mika, a title, one sentence and a single action.
struct MikaMoment<Extra: View>: View {
    let mood: MikaMood
    var chip: String? = nil
    let title: String
    let message: String
    let cta: String
    let action: () -> Void
    @ViewBuilder var extra: () -> Extra

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                if let chip {
                    Text(chip)
                        .font(.mi(13, .heavy))
                        .foregroundStyle(Color.miBlueDeep)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Color.miBlueSoft, in: Capsule())
                        .padding(.bottom, 18)
                        .appearUp(delay: 0.05)
                }
                Mika(mood: mood)
                    .appearPop(delay: 0.1)
                Text(title)
                    .font(.mi(30, .black))
                    .foregroundStyle(Color.miInk)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 22)
                    .appearUp(delay: 0.25)
                    .accessibilityAddTraits(.isHeader)
                Text(message)
                    .font(.mi(16, .semibold))
                    .foregroundStyle(Color.miInk2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 10)
                    .appearUp(delay: 0.35)
                extra()
                    .padding(.top, 24)
                    .appearUp(delay: 0.45)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 28)
            .padding(.top, 36)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton(cta, action: action)
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 12)
                .background(Color.white)
        }
    }
}

// MARK: - 5b · Welcome, name

struct WelcomeNameStep: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var flow: OnboardingState

    var body: some View {
        MikaMoment(
            mood: .happy,
            title: String(localized: "Welcome, \(model.displayName)!"),
            message: String(localized: "I’m Mika. I’ll be with you from your first word to your first real conversation."),
            cta: String(localized: "Let’s go"),
            action: { flow.next() }
        ) {
            Text("A few quick questions, then your plan.")
                .font(.mi(14, .heavy))
                .foregroundStyle(Color.miBlue)
                .multilineTextAlignment(.center)
        }
        .onAppear { Haptics.impact(.light) }
    }
}

// MARK: - 9b · A reply to what got in the way

struct BlockerReplyStep: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var flow: OnboardingState

    private struct Reply {
        let said: String
        let title: String
        let message: String
        let highlight: String
    }

    private var reply: Reply {
        let name = model.displayName
        switch flow.blockers.min() ?? 1 {
        case 0:
            return Reply(
                said: String(localized: "No time"),
                title: String(localized: "Five minutes is enough, \(name)"),
                message: String(localized: "Lessons are short on purpose. I’ll fit them around your day, not the other way round."),
                highlight: String(localized: "One short lesson a day keeps you moving")
            )
        case 2:
            return Reply(
                said: String(localized: "It felt too hard"),
                title: String(localized: "One small step at a time"),
                message: String(localized: "No walls of characters. You’ll learn a few words, use them, then add the next ones."),
                highlight: String(localized: "A few new words per lesson, never more")
            )
        case 3:
            return Reply(
                said: String(localized: "I got bored"),
                title: String(localized: "Then let’s keep it lively, \(name)"),
                message: String(localized: "Listening, speaking, building sentences, tracing characters: no two minutes look the same."),
                highlight: String(localized: "Four kinds of exercises in every lesson")
            )
        default:
            return Reply(
                said: String(localized: "I forgot everything"),
                title: String(localized: "Forgetting is normal, \(name)"),
                message: String(localized: "Your brain drops what it doesn’t reuse. So I’ll bring each word back just before it slips away."),
                highlight: String(localized: "One word, four well-timed reviews")
            )
        }
    }

    private var showsReviewDays: Bool {
        (flow.blockers.min() ?? 1) == 1
    }

    var body: some View {
        let current = reply
        return MikaMoment(
            mood: .wink,
            chip: String(localized: "You said: \(current.said)"),
            title: current.title,
            message: current.message,
            cta: String(localized: "Good to know"),
            action: { flow.next() }
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Text(current.highlight)
                    .font(.mi(14, .heavy))
                    .foregroundStyle(Color.miBlueDeep)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if showsReviewDays {
                    HStack(spacing: 8) {
                        ForEach([1, 3, 7, 16], id: \.self) { day in
                            VStack(spacing: 0) {
                                Text("Day")
                                    .font(.mi(11, .heavy))
                                    .foregroundStyle(Color.miMuted)
                                Text("\(day)")
                                    .font(.mi(20, .black))
                                    .foregroundStyle(Color.miBlue)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Reviews on day 1, 3, 7 and 16")
                }
            }
            .padding(16)
            .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .onAppear { Haptics.impact(.light) }
    }
}

// MARK: - 13b · How we will work

struct HowWeWorkStep: View {
    @EnvironmentObject private var flow: OnboardingState

    var body: some View {
        MikaMoment(
            mood: .happy,
            title: String(localized: "Now, here’s how we’ll learn together"),
            message: String(localized: "Chinese in 60 seconds: the few ideas that make everything else easier."),
            cta: String(localized: "Show me"),
            action: { flow.next() }
        ) {
            EmptyView()
        }
        .onAppear { Haptics.impact(.light) }
    }
}

// MARK: - 17b · Good job

struct GoodJobStep: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var flow: OnboardingState

    var body: some View {
        MikaMoment(
            mood: .bravo,
            title: String(localized: "Good job, \(model.displayName)!"),
            message: String(localized: "You just read pinyin, heard the four tones and wrote your first character."),
            cta: String(localized: "Build my plan"),
            action: { flow.next() }
        ) {
            HStack(spacing: 10) {
                stat(value: "2", label: String(localized: "words read"), fill: .miBlueSoft, hanzi: false)
                stat(value: "4", label: String(localized: "tones heard"), fill: .miYellowSoft, hanzi: false)
                stat(value: "人", label: String(localized: "written"), fill: .miGreenSoft, hanzi: true)
            }
        }
        .onAppear { Haptics.success() }
    }

    private func stat(value: String, label: String, fill: Color, hanzi: Bool) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(hanzi ? .hanzi(22) : .mi(22, .black))
                .foregroundStyle(Color.miInk)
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

// MARK: - Plane wipe

/// A plane crosses the screen and pulls a blue sheet over it; the plan then appears on that blue.
struct PlaneWipe: View {
    @State private var covered = false
    @State private var planeX: CGFloat = -0.25
    @State private var faded = false

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .leading) {
                Color.miBlue
                    .frame(width: width * 1.6)
                    .clipShape(UnevenRoundedRectangle(
                        topLeadingRadius: 0,
                        bottomLeadingRadius: 0,
                        bottomTrailingRadius: proxy.size.height / 2,
                        topTrailingRadius: proxy.size.height / 2,
                        style: .continuous
                    ))
                    .offset(x: covered ? 0 : -width * 1.7)
                    .opacity(faded ? 0 : 1)
                Image(systemName: "airplane")
                    .font(.system(size: 56, weight: .bold))
                    .foregroundStyle(.white)
                    .position(x: width * planeX, y: proxy.size.height / 2)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task {
            withAnimation(.easeIn(duration: 0.7)) {
                covered = true
                planeX = 0.85
            }
            try? await Task.sleep(nanoseconds: 760_000_000)
            withAnimation(.easeOut(duration: 0.55)) {
                planeX = 1.4
                faded = true
            }
        }
    }
}
