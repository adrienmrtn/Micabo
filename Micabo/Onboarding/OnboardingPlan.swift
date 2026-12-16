import SwiftUI
import UserNotifications

// MARK: - 18 · Building the plan

struct BuildingStep: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var flow: OnboardingState
    @State private var percent = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let steps = [
        String(localized: "Reading your answers"),
        String(localized: "Choosing your first chapter"),
        String(localized: "Scheduling smart reviews"),
        String(localized: "Setting your daily rhythm")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 24)

            Mika(mood: .thinking, width: 104)
                .padding(.leading, -8)
                .padding(.bottom, 10)

            Text("\(percent)%")
                .font(.mi(44, .black))
                .foregroundStyle(Color.miBlue)
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(percent)))
                .accessibilityLabel("\(percent) percent")
            Text("Building your plan, \(model.displayName)")
                .font(.mi(26, .black))
                .foregroundStyle(Color.miInk)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)

            VStack(alignment: .leading, spacing: 0) {
                ForEach(steps.indices, id: \.self) { index in
                    let done = percent >= (index + 1) * 25
                    HStack(spacing: 14) {
                        ZStack {
                            Circle().fill(Color.white)
                            Circle().strokeBorder(Color.miLineStrong, lineWidth: 2)
                            if done {
                                CheckMark(size: 28, color: .miGreen)
                                    .transition(.scale.combined(with: .opacity))
                            }
                        }
                        .frame(width: 28, height: 28)
                        Text(steps[index])
                            .font(.mi(17, .heavy))
                            .foregroundStyle(done ? Color.miInk : Color.miMuted)
                    }
                    .frame(height: 64)
                    .animation(.miBouncy, value: done)
                }
            }
            .background(alignment: .leading) {
                Rectangle()
                    .fill(Color.miLine)
                    .frame(width: 2)
                    .padding(.vertical, 32)
                    .padding(.leading, 13)
            }
            .padding(.top, 28)

            Spacer(minLength: 24)
            Spacer(minLength: 0)

            ZStack {
                if percent >= 100 {
                    PrimaryButton(String(localized: "See my plan")) { flow.flyToPlan(reduceMotion: reduceMotion) }
                        .transition(.opacity.combined(with: .offset(y: 16)))
                } else {
                    Text("Almost there…")
                        .font(.mi(14, .bold))
                        .foregroundStyle(Color.miMuted)
                        .frame(maxWidth: .infinity)
                        .transition(.opacity)
                }
            }
            .frame(height: 56)
            .animation(.miSmooth, value: percent >= 100)
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 12)
        .task { await run() }
    }

    private func run() async {
        if reduceMotion {
            percent = 100
            return
        }
        for value in 1...100 {
            do {
                try await Task.sleep(nanoseconds: 40_000_000)
            } catch {
                return
            }
            withAnimation(.linear(duration: 0.04)) { percent = value }
            if value % 25 == 0 {
                if value == 100 { Haptics.success() } else { Haptics.impact(.medium) }
            }
        }
    }
}

// MARK: - 19 · Your plan

struct PlanStep: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var flow: OnboardingState

    private var focus: (title: String, detail: String) {
        switch flow.priority ?? 1 {
        case 0: return (String(localized: "Speaking"), String(localized: "Tones in every lesson"))
        case 2: return (String(localized: "Listening"), String(localized: "Real audio every lesson"))
        default: return (String(localized: "Writing"), String(localized: "Tracing every lesson"))
        }
    }

    private var lessons: String {
        switch model.dailyMinutes {
        case 5: return String(localized: "1 short lesson")
        case 15: return String(localized: "2 lessons + reviews")
        case 20: return String(localized: "3 lessons + reviews")
        default: return String(localized: "1 lesson + reviews")
        }
    }

    var body: some View {
        OnboardingPage(title: String(localized: "\(model.displayName), your plan is ready"), onBlue: true) {
            VStack(alignment: .leading, spacing: 22) {
                planCard
                    .appearUp(delay: 0.1)

                VStack(alignment: .leading, spacing: 10) {
                    Eyebrow(String(localized: "Already learned"), color: .white)
                    HStack(spacing: 10) {
                        ForEach(Array(["人", "大", "口"].enumerated()), id: \.offset) { index, character in
                            HanziTile(character: character, background: .white, foreground: .miBlue)
                                .appearPop(delay: 0.4 + Double(index) * 0.1)
                        }
                    }
                }
            }
        } footer: {
            PrimaryButton(String(localized: "See my first 30 days"), kind: .whiteBlue) { flow.next() }
        }
    }

    private var planCard: some View {
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                HStack {
                    Text("Micabo plan")
                    Spacer()
                    Text("HSK 1")
                }
                .font(.mi(12, .heavy))
                .tracking(0.7)
                .textCase(.uppercase)
                .opacity(0.85)

                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Day 1").font(.mi(30, .black))
                        Text("Today").font(.mi(12, .bold)).opacity(0.85)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 20, weight: .bold))
                        .opacity(0.8)
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("Day 30").font(.mi(30, .black))
                        Text("First dialogue").font(.mi(12, .bold)).opacity(0.85)
                    }
                }
            }
            .foregroundStyle(Color.miBlueDeep)
            .padding(18)
            .background(Color.miBlueSoft)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], alignment: .leading, spacing: 16) {
                fact(String(localized: "Daily"), String(localized: "\(model.dailyMinutes) min"), lessons)
                fact(String(localized: "Focus"), focus.title, focus.detail)
                fact(String(localized: "Reviews"), String(localized: "Smart"), String(localized: "Before you forget"))
                fact(String(localized: "Start"), String(localized: "Chapter 1"), String(localized: "Greetings"))
            }
            .padding(18)
            .background(Color.white)
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: Color.miNavy.opacity(0.28), radius: 18, y: 8)
        .cardBorder(radius: 26)
    }

    private func fact(_ label: String, _ value: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.mi(11, .heavy))
                .tracking(0.6)
                .textCase(.uppercase)
                .foregroundStyle(Color.miMuted2)
            Text(value)
                .font(.mi(18, .black))
                .foregroundStyle(Color.miInk)
            Text(detail)
                .font(.mi(12, .bold))
                .foregroundStyle(Color.miMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - 20 · 30-day journey

struct JourneyStep: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var flow: OnboardingState
    @State private var drawn = false

    private struct Week: Identifiable {
        let id: Int
        let label: String
        let title: String
        let phrase: String
        let tint: Color
        let fill: Color
        let symbol: String?
    }

    private var weeks: [Week] {
        [
            Week(id: 0, label: String(localized: "Week 1 · Now"), title: String(localized: "Hello & pinyin"), phrase: "“你好，我叫 \(model.displayName)。”", tint: .miBlue, fill: .miBlueTint, symbol: "bubble.left.fill"),
            Week(id: 1, label: String(localized: "Week 2"), title: String(localized: "Numbers & food"), phrase: "“我要一碗面。”", tint: Color(hex: 0x8A6100), fill: .miYellowSoft, symbol: nil),
            Week(id: 2, label: String(localized: "Week 3"), title: String(localized: "At the market"), phrase: "“这个多少钱？”", tint: .miGreenDark, fill: .miGreenSoft, symbol: "bag.fill"),
            Week(id: 3, label: String(localized: "Week 4"), title: String(localized: "First dialogue"), phrase: "“我在学中文。”", tint: Color(hex: 0xC0392B), fill: .miRedSoft, symbol: "bubble.left.and.bubble.right.fill")
        ]
    }

    var body: some View {
        OnboardingPage(title: String(localized: "Your journey to day 30")) {
            VStack(spacing: 14) {
                VStack(spacing: 0) {
                    ForEach(weeks) { week in
                        weekRow(week)
                            .appearUp(delay: 0.15 + Double(week.id) * 0.18)
                    }
                }
                .background {
                    JourneyPath(rows: weeks.count, rowHeight: 104, inset: 38)
                        .trim(from: 0, to: drawn ? 1 : 0)
                        .stroke(Color.miDot, style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [2, 10]))
                        .animation(.easeInOut(duration: 1.4), value: drawn)
                }

                Text("Day 30: your first real conversation")
                    .font(.mi(14, .heavy))
                    .foregroundStyle(Color.miYellowInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.miYellowSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .appearUp(delay: 0.9)
            }
            .padding(.top, -8)
        } footer: {
            PrimaryButton(String(localized: "I’m in")) { flow.next() }
        }
        .onAppear { drawn = true }
    }

    private func weekRow(_ week: Week) -> some View {
        let leading = week.id.isMultiple(of: 2)
        return HStack(spacing: 14) {
            if !leading { Spacer(minLength: 0) }
            if leading { badge(week) }
            VStack(alignment: leading ? .leading : .trailing, spacing: 2) {
                Text(week.label)
                    .font(.mi(11, .black))
                    .tracking(0.6)
                    .textCase(.uppercase)
                    .foregroundStyle(week.tint)
                Text(week.title)
                    .font(.mi(17, .black))
                    .foregroundStyle(Color.miInk)
                Text(week.phrase)
                    .font(.hanzi(14, .medium))
                    .foregroundStyle(Color.miInk2)
            }
            if !leading { badge(week) }
            if leading { Spacer(minLength: 0) }
        }
        .frame(height: 104)
        .accessibilityElement(children: .combine)
    }

    private func badge(_ week: Week) -> some View {
        ZStack {
            Circle().fill(week.fill)
            Circle().strokeBorder(week.id == 0 ? Color.miBlue : week.fill, lineWidth: 3)
            if let symbol = week.symbol {
                Image(systemName: symbol)
                    .font(.system(size: 30))
                    .foregroundStyle(week.tint)
            } else {
                BowlIllustration().frame(width: 46)
            }
        }
        .frame(width: 76, height: 76)
        .background(Color.white, in: Circle())
    }
}

/// Dotted S-curve that links the week badges, alternating left and right.
private struct JourneyPath: Shape {
    let rows: Int
    let rowHeight: CGFloat
    let inset: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        func point(_ row: Int) -> CGPoint {
            CGPoint(
                x: row.isMultiple(of: 2) ? rect.minX + inset : rect.maxX - inset,
                y: rect.minY + rowHeight * (CGFloat(row) + 0.5)
            )
        }
        path.move(to: point(0))
        for row in 1..<max(rows, 1) {
            let from = point(row - 1)
            let to = point(row)
            path.addCurve(
                to: to,
                control1: CGPoint(x: from.x, y: from.y + rowHeight * 0.56),
                control2: CGPoint(x: to.x, y: to.y - rowHeight * 0.54)
            )
        }
        return path
    }
}

// MARK: - 21 · Hold to commit

struct CommitStep: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var flow: OnboardingState
    @State private var holding = false

    private let promises = [
        String(localized: "I’ll show up, even on busy days"),
        String(localized: "I’ll let Micabo remind me once a day"),
        String(localized: "I’ll be kind to myself when I make mistakes")
    ]

    var body: some View {
        OnboardingPage(title: String(localized: "Make it official")) {
            VStack(spacing: 22) {
                contract
                holdButton
            }
        } footer: {
            EmptyView()
        }
    }

    private var contract: some View {
        VStack(alignment: .leading, spacing: 14) {
            pledge
                .font(.mi(18, .semibold))
                .foregroundStyle(Color.miInk)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(promises, id: \.self) { promise in
                    HStack(spacing: 10) {
                        CheckMark(size: 20, color: .miGreen)
                        Text(promise)
                            .font(.mi(14, .bold))
                            .foregroundStyle(Color.miInk2)
                    }
                }
            }

            HStack(alignment: .lastTextBaseline) {
                Text(model.displayName)
                    .font(.custom("SnellRoundhand-Bold", size: 30))
                    .foregroundStyle(Color.miBlue)
                Spacer()
                Text("Day 1 of 30")
                    .font(.mi(12, .bold))
                    .foregroundStyle(Color.miMuted2)
            }
            .padding(.top, 4)
        }
        .padding(18)
        .background(Color(hex: 0xFFFDF7), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .cardBorder(radius: 20, color: Color(hex: 0xEEE3CC))
    }

    /// The sentence the user signs, with the name and the numbers emphasised.
    private var pledge: Text {
        let opening = Text("I, ") + Text(model.displayName).fontWeight(.black)
        let pace = Text(", commit to learning Chinese ")
            + Text("\(model.dailyMinutes) minutes a day").fontWeight(.black).foregroundColor(.miBlue)
        let span = Text(" for the next ") + Text("30 days").fontWeight(.black).foregroundColor(.miBlue)
        return opening + pace + span + Text(".")
    }

    private var holdButton: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(Color.miTrack, lineWidth: 8)
                Circle()
                    .trim(from: 0, to: holding ? 1 : 0)
                    .stroke(Color.miBlue, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(holding ? .linear(duration: 2) : .easeOut(duration: 0.3), value: holding)
                Image(systemName: "touchid")
                    .font(.system(size: 44, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 112, height: 112)
                    .background(Color.miBlue, in: Circle())
                    .scaleEffect(holding ? 0.94 : 1)
                    .animation(.miSnappy, value: holding)
            }
            .frame(width: 148, height: 148)
            .contentShape(Circle())
            .onLongPressGesture(minimumDuration: 2, maximumDistance: 80) {
                Haptics.success()
                withAnimation(.miSmooth) { flow.signed = true }
            } onPressingChanged: { pressing in
                holding = pressing
            }
            .task(id: holding) {
                guard holding else { return }
                // A heartbeat that grows stronger while the finger stays down.
                var beat = 0
                while !Task.isCancelled {
                    Haptics.impact(.soft, intensity: min(1, 0.35 + CGFloat(beat) * 0.06))
                    beat += 1
                    try? await Task.sleep(nanoseconds: 160_000_000)
                }
            }
            .accessibilityElement()
            .accessibilityLabel("Hold to commit")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                Haptics.success()
                withAnimation(.miSmooth) { flow.signed = true }
            }

            Text(holding ? "Keep holding…" : "Hold to commit")
                .font(.mi(16, .black))
                .foregroundStyle(Color.miInk)
                .padding(.top, 6)
            Text("Press and hold for 2 seconds")
                .font(.mi(12, .bold))
                .foregroundStyle(Color.miMuted2)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 22 · Reminder

struct ReminderStep: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var flow: OnboardingState
    @State private var requesting = false

    private let presets: [(symbol: String, title: String, hour: Int, minute: Int)] = [
        ("sun.max", String(localized: "Morning"), 8, 0),
        ("clock", String(localized: "Lunch"), 12, 30),
        ("moon", String(localized: "Evening"), 19, 0)
    ]

    private var timeLabel: String {
        model.reminderTime.formatted(date: .omitted, time: .shortened)
    }

    var body: some View {
        OnboardingPage(
            title: String(localized: "When should we remind you?"),
            subtitle: String(localized: "One gentle nudge a day. That’s it.")
        ) {
            VStack(spacing: 10) {
                ForEach(presets.indices, id: \.self) { index in
                    let preset = presets[index]
                    OptionRow(
                        icon: .symbol(preset.symbol),
                        title: preset.title,
                        subtitle: time(preset.hour, preset.minute).formatted(date: .omitted, time: .shortened),
                        selected: flow.reminderChoice == index
                    ) {
                        flow.reminderChoice = index
                        model.reminderTime = time(preset.hour, preset.minute)
                    }
                }
                OptionRow(
                    icon: .symbol("plus"),
                    title: String(localized: "Pick a time"),
                    selected: flow.reminderChoice == 3
                ) {
                    flow.reminderChoice = 3
                }
                if flow.reminderChoice == 3 {
                    DatePicker("Reminder time", selection: $model.reminderTime, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .frame(height: 120)
                        .clipped()
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                }

                notificationPreview
                    .padding(.top, 10)
            }
            .animation(.miSmooth, value: flow.reminderChoice)
        } footer: {
            PrimaryButton(String(localized: "Allow reminders")) {
                Task { await allow() }
            }
            .disabled(requesting)
            LinkButton(String(localized: "Not now")) { flow.next() }
        }
    }

    private var notificationPreview: some View {
        HStack(spacing: 12) {
            Text("m")
                .font(.mi(24, .black))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Color.miBlue, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text("Micabo").textCase(.uppercase)
                    Spacer()
                    Text(timeLabel)
                        .contentTransition(.numericText())
                }
                .font(.mi(12, .bold))
                .foregroundStyle(Color.miMuted)
                Text("\(model.displayName), \(model.dailyMinutes) minutes to keep day 2 going?")
                    .font(.mi(14, .heavy))
                    .foregroundStyle(Color.miInk)
            }
        }
        .padding(14)
        .background(Color.miFill, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Preview: \(model.displayName), \(model.dailyMinutes) minutes to keep day 2 going? At \(timeLabel)")
    }

    private func time(_ hour: Int, _ minute: Int) -> Date {
        Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date()
    }

    @MainActor
    private func allow() async {
        requesting = true
        let granted = await Reminders.enable(at: model.reminderTime, name: model.displayName, minutes: model.dailyMinutes)
        model.remindersEnabled = granted
        requesting = false
        flow.next()
    }
}

/// Daily local notification. The only real system integration in the shell.
enum Reminders {
    private static let identifier = "daily-reminder"

    /// Asks for permission (the system prompt appears once) and schedules the daily nudge.
    static func enable(at time: Date, name: String, minutes: Int) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        guard granted else { return false }

        let content = UNMutableNotificationContent()
        content.title = "Micabo"
        content.body = String(localized: "\(name), \(minutes) minutes to keep your streak going?")
        content.sound = .default

        let components = Calendar.current.dateComponents([.hour, .minute], from: time)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        try? await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
        return true
    }

    static func disable() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}

// MARK: - 23 · Account

struct AccountStep: View {
    @EnvironmentObject private var flow: OnboardingState
    @EnvironmentObject private var auth: AuthController

    var body: some View {
        OnboardingPage(
            title: String(localized: "Save your progress"),
            subtitle: String(localized: "Keep your plan and your streak on every device.")
        ) {
            VStack(spacing: 12) {
                if let user = auth.user {
                    HStack(spacing: 12) {
                        CheckMark(size: 28, color: .miGreen)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Signed in as \(user.label)")
                                .font(.mi(16, .black))
                                .foregroundStyle(Color.miInk)
                            Text("Your progress is saved to your account.")
                                .font(.mi(13, .semibold))
                                .foregroundStyle(Color.miInk2)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(14)
                    .background(Color.miGreenSoft, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    PrimaryButton(String(localized: "Continue")) { flow.next() }
                } else {
                    SignInPanel()
                }

                Text("By continuing you agree to our [Terms](https://micabo.app/terms) and [Privacy Policy](https://micabo.app/privacy).")
                    .font(.mi(12, .semibold))
                    .foregroundStyle(Color.miMuted2)
                    .tint(.miBlue)
                    .multilineTextAlignment(.center)
                    .padding(.top, 8)
            }
        } footer: {
            if auth.user == nil {
                LinkButton(String(localized: "Maybe later")) { flow.next() }
            }
        }
        .onChange(of: auth.session?.user.id) { old, signedIn in
            if old == nil, signedIn != nil { flow.next() }
        }
    }
}
