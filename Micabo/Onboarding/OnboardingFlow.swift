import SwiftUI

// MARK: - Steps

enum OnboardingStep: Int, CaseIterable {
    case welcome, introMap, introWorld, introTurn
    case name, welcomeName, reasons, languages, tried, blockers, blockerReply, level, priority, pace
    case memory, howWeWork, pinyin, tones, pictures, trace, goodJob
    case building, plan, journey, commit, reminder, account, paywall

    /// Progress bar value, for the steps that show one.
    var progress: Double? {
        switch self {
        case .name: return 0.06
        case .welcomeName: return 0.08
        case .reasons: return 0.11
        case .languages: return 0.17
        case .tried: return 0.22
        case .blockers: return 0.28
        case .blockerReply: return 0.30
        case .level: return 0.33
        case .priority: return 0.39
        case .pace: return 0.44
        case .memory: return 0.50
        case .howWeWork: return 0.53
        case .pinyin: return 0.56
        case .tones: return 0.61
        case .pictures: return 0.67
        case .trace: return 0.72
        case .goodJob: return 0.75
        case .plan: return 0.79
        case .journey: return 0.84
        case .commit: return 0.89
        case .reminder: return 0.94
        case .account: return 1.0
        default: return nil
        }
    }

    var isIntro: Bool {
        self == .introMap || self == .introWorld || self == .introTurn
    }

    var showsHeader: Bool {
        isIntro || progress != nil
    }
}

// MARK: - State

final class OnboardingState: ObservableObject {
    @Published var step: OnboardingStep = .welcome
    @Published var forward = true
    @Published var signed = false
    @Published var planeWipe = false

    // Answers (kept in memory for the shell; send to the backend later).
    @Published var reasons: Set<Int> = []
    @Published var languages: Int?
    @Published var tried: Int?
    @Published var blockers: Set<Int> = []
    @Published var level: Int?
    @Published var priority: Int?
    @Published var reminderChoice: Int? = 2

    func next() {
        guard let target = OnboardingStep(rawValue: step.rawValue + 1) else { return }
        go(to: target, forward: true)
    }

    func back() {
        // The loading screen is never shown again on the way back.
        let previous: OnboardingStep? = step == .plan ? .goodJob : OnboardingStep(rawValue: step.rawValue - 1)
        guard let target = previous else { return }
        go(to: target, forward: false)
    }

    /// Loading screen → plan: a plane pulls a blue sheet across, and the plan appears on it.
    func flyToPlan(reduceMotion: Bool) {
        guard !reduceMotion else {
            go(to: .plan)
            return
        }
        guard !planeWipe else { return }
        Haptics.impact(.medium)
        planeWipe = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.72) { [weak self] in
            guard let self else { return }
            self.forward = true
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { self.step = .plan }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.45) { [weak self] in
            self?.planeWipe = false
        }
    }

    func go(to target: OnboardingStep, forward: Bool = true) {
        self.forward = forward
        withAnimation(.miSmooth) { step = target }
    }
}

// MARK: - Container

struct OnboardingFlow: View {
    @EnvironmentObject private var model: AppModel
    @StateObject private var flow = OnboardingState()

    var body: some View {
        ZStack {
            (flow.step == .introMap ? Color.miNavy : (flow.step == .plan ? Color.miBlue : Color.white))
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.35), value: flow.step)

            VStack(spacing: 0) {
                if flow.step.showsHeader {
                    OnboardingHeader()
                        .transition(.opacity)
                }
                ZStack {
                    stepView
                        .id(flow.step)
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .offset(x: flow.forward ? 44 : -44)),
                            removal: .opacity
                        ))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if flow.planeWipe {
                PlaneWipe()
                    .zIndex(3)
            }

            if flow.signed {
                SignedOverlay()
                    .transition(.opacity.combined(with: .scale(scale: 1.06)))
                    .zIndex(2)
            }
        }
        .environmentObject(flow)
        .preferredColorScheme(flow.step == .introMap || flow.step == .plan ? .dark : .light)
    }

    @ViewBuilder
    private var stepView: some View {
        switch flow.step {
        case .welcome: WelcomeStep()
        case .introMap: IntroMapStep()
        case .introWorld: IntroWorldStep()
        case .introTurn: IntroTurnStep()
        case .name: NameStep()
        case .welcomeName: WelcomeNameStep()
        case .reasons: ReasonsStep()
        case .languages: LanguagesStep()
        case .tried: TriedStep()
        case .blockers: BlockersStep()
        case .blockerReply: BlockerReplyStep()
        case .level: LevelStep()
        case .priority: PriorityStep()
        case .pace: PaceStep()
        case .memory: MemoryStep()
        case .howWeWork: HowWeWorkStep()
        case .pinyin: PinyinStep()
        case .tones: TonesStep()
        case .pictures: PicturesStep()
        case .trace: TraceStep()
        case .goodJob: GoodJobStep()
        case .building: BuildingStep()
        case .plan: PlanStep()
        case .journey: JourneyStep()
        case .commit: CommitStep()
        case .reminder: ReminderStep()
        case .account: AccountStep()
        case .paywall:
            PaywallView { model.hasOnboarded = true }
        }
    }
}

// MARK: - Header

/// Back button plus either the progress bar or a Skip action. Stays in place across steps.
struct OnboardingHeader: View {
    @EnvironmentObject private var flow: OnboardingState

    var body: some View {
        let dark = flow.step == .introMap || flow.step == .plan
        let onBlue = flow.step == .plan
        HStack(spacing: 8) {
            IconButton(
                systemName: "chevron.left",
                iconSize: 20,
                foreground: dark ? .white : .miMuted,
                label: String(localized: "Back")
            ) {
                flow.back()
            }
            if flow.step.isIntro {
                Spacer()
                Button {
                    flow.go(to: .name)
                } label: {
                    Text("Skip")
                        .font(.mi(14, .heavy))
                        .foregroundStyle(dark ? Color.white.opacity(0.85) : Color.miMuted)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle())
                .padding(.trailing, 8)
            } else {
                ProgressBar(
                    value: flow.step.progress ?? 0,
                    tint: onBlue ? .white : .miGreen,
                    track: onBlue ? Color.white.opacity(0.28) : .miTrack
                )
                Color.clear.frame(width: 44, height: 1)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 48)
    }
}

// MARK: - Page scaffold

/// Title, optional subtitle, scrolling content and a pinned footer for the actions.
struct OnboardingPage<Content: View, Footer: View>: View {
    var eyebrow: String? = nil
    let title: String
    var subtitle: String? = nil
    var scrolls = true
    var onBlue = false
    @ViewBuilder var content: () -> Content
    @ViewBuilder var footer: () -> Footer

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if let eyebrow {
                    Eyebrow(eyebrow).padding(.bottom, 6)
                }
                Text(title)
                    .font(.mi(26, .black))
                    .foregroundStyle(onBlue ? Color.white : Color.miInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle)
                        .font(.mi(15, .semibold))
                        .foregroundStyle(Color.miInk2)
                        .padding(.top, 8)
                        .fixedSize(horizontal: false, vertical: true)
                }
                content()
                    .padding(.top, 20)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDisabled(!scrolls)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 2) {
                footer()
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 12)
            .background(onBlue ? Color.miBlue : Color.white)
        }
    }
}

// MARK: - Signed overlay

/// Full-screen celebration after the hold-to-commit gesture.
struct SignedOverlay: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var flow: OnboardingState

    var body: some View {
        ZStack {
            Color.miBlue.ignoresSafeArea()
            ConfettiView(colors: [.miYellow, .miGreen, .white])
                .ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer()
                Text("Signed")
                    .font(.mi(14, .heavy))
                    .tracking(1)
                    .textCase(.uppercase)
                    .opacity(0.85)
                    .appearUp(delay: 0.1)
                Text("Day 1\nof 30")
                    .font(.mi(56, .black))
                    .multilineTextAlignment(.center)
                    .padding(.top, 10)
                    .appearPop(delay: 0.2)
                Text("starts now, \(model.displayName).")
                    .font(.mi(18, .heavy))
                    .padding(.top, 12)
                    .appearUp(delay: 0.45)
                Spacer()
                PrimaryButton(String(localized: "Continue"), kind: .whiteBlue) {
                    withAnimation(.easeInOut(duration: 0.3)) { flow.signed = false }
                    flow.next()
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
                .appearUp(delay: 0.7)
            }
            .foregroundStyle(.white)
        }
    }
}
