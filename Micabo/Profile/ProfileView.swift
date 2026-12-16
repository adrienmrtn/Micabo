import SwiftUI
import Charts

/// Profile tab: streak, words learned and recent activity, all from the learner's real history.
struct ProfileView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    header
                    StreakCard(streak: model.streak, active: activeThisWeek, today: Self.weekdayIndex(Date()))
                        .appearUp(delay: 0.05)
                    WordsLearnedCard(series: learnedSeries)
                        .appearUp(delay: 0.12)
                    ActivityCard(levels: activityLevels)
                        .appearUp(delay: 0.19)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Color.white)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.miInk2)
                    }
                    .accessibilityLabel("Settings")
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }

    // MARK: Real figures

    /// Monday = 0 … Sunday = 6.
    static func weekdayIndex(_ date: Date) -> Int {
        (Calendar.current.component(.weekday, from: date) + 5) % 7
    }

    /// One-letter weekday names in the learner's language, Monday first.
    static var weekdayInitials: [String] {
        let symbols = Calendar.current.veryShortStandaloneWeekdaySymbols
        guard symbols.count == 7 else { return ["M", "T", "W", "T", "F", "S", "S"] }
        return Array(symbols[1...]) + [symbols[0]]
    }

    /// Start of the day `offset` days from today (negative = past).
    private func day(_ offset: Int) -> Date {
        let calendar = Calendar.current
        return calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: Date())) ?? Date()
    }

    /// Which days of the current week (Monday first) have activity.
    private var activeThisWeek: [Bool] {
        let today = Self.weekdayIndex(Date())
        return (0..<7).map { index in
            index <= today && model.activity(on: day(index - today)) > 0
        }
    }

    /// Words and phrases known at the end of each of the last 28 days.
    private var learnedSeries: [Int] {
        let lessons = ContentStore.shared.lessons.filter { model.completedLessons.contains($0.id) }
        return (0..<28).map { index in
            let end = day(index - 26)
            var seen: Set<String> = []
            for lesson in lessons where (model.lessonDates[lesson.id] ?? .distantPast) < end {
                for item in lesson.items { seen.insert(item.hanzi) }
            }
            return seen.count
        }
    }

    /// Five weeks of activity ending with the current week: 0 to 3, or -1 for days to come.
    private var activityLevels: [Int] {
        let today = Self.weekdayIndex(Date())
        return (0..<35).map { index in
            let offset = index - 28 - today
            if offset > 0 { return -1 }
            let count = model.activity(on: day(offset))
            if count == 0 { return 0 }
            if count < 10 { return 1 }
            return count < 25 ? 2 : 3
        }
    }

    private var chapterLine: String {
        let chapters = ContentStore.shared.chapters
        let current = chapters.first { chapter in
            chapter.lessons.contains { !model.completedLessons.contains($0.id) }
        } ?? chapters.last
        return String(localized: "Chapter \(current?.number ?? 1) of \(chapters.count) · \(model.learnedItems.count) words and phrases")
    }

    private var header: some View {
        HStack(spacing: 14) {
            Text(model.initial)
                .font(.mi(22, .black))
                .foregroundStyle(Color.miInk)
                .frame(width: 52, height: 52)
                .background(Color.miYellow, in: Circle())
            VStack(alignment: .leading, spacing: 1) {
                Text(model.displayName)
                    .font(.mi(22, .black))
                    .foregroundStyle(Color.miInk)
                Text(chapterLine)
                    .font(.mi(13, .bold))
                    .foregroundStyle(Color.miMuted)
            }
            Spacer()
        }
        .padding(.top, 4)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Streak

private struct StreakCard: View {
    let streak: Int
    /// Monday first: whether each day of this week has activity.
    let active: [Bool]
    /// Index of today in the week, Monday = 0.
    let today: Int

    private let days = ProfileView.weekdayInitials

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(Color.miOrange)
                    .symbolEffect(.bounce, value: streak)
                Text(streak == 0 ? "Start your streak today" : "\(streak)-day streak")
                    .font(.mi(22, .black))
                    .foregroundStyle(Color.miInk)
            }
            HStack(spacing: 0) {
                ForEach(days.indices, id: \.self) { index in
                    dayDot(index)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.miOrangeSoft, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(streak) day streak")
    }

    private func dayDot(_ index: Int) -> some View {
        let done = active.indices.contains(index) && active[index]
        let isToday = index == today
        return Text(days[index])
            .font(.mi(12, .black))
            .foregroundStyle(done ? Color.white : (isToday ? Color(hex: 0x8A3E00) : Color.miMuted2))
            .frame(width: 30, height: 30)
            .background(done ? Color.miOrange : Color.white, in: Circle())
            .overlay {
                if isToday {
                    Circle().strokeBorder(Color.miOrange, lineWidth: 2)
                }
            }
            .appearPop(delay: 0.15 + Double(index) * 0.05)
    }
}

// MARK: - Words learned

private struct WordsLearnedCard: View {
    /// Cumulative count for each of the last 28 days, oldest first.
    let series: [Int]

    private struct Point: Identifiable {
        let id: Int
        let words: Double
    }

    private var points: [Point] {
        series.enumerated().map { Point(id: $0.offset, words: Double($0.element)) }
    }

    private var total: Int { series.last ?? 0 }

    private var recent: Int {
        guard series.count > 14 else { return total }
        return total - series[series.count - 15]
    }

    private var top: Double {
        max(10, (Double(total) * 1.15).rounded(.up))
    }

    @State private var drawn = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Words learned")
                    .font(.mi(16, .black))
                    .foregroundStyle(Color.miInk)
                Spacer()
                Text("\(total)")
                    .font(.mi(22, .black))
                    .foregroundStyle(Color.miBlue)
            }
            Text(total == 0 ? "Finish a lesson to start the curve" : "+\(recent) in the last 2 weeks")
                .font(.mi(13, .bold))
                .foregroundStyle(Color.miMuted)
                .padding(.top, 1)

            Chart(points) { point in
                AreaMark(
                    x: .value("Day", point.id),
                    y: .value("Words", point.words)
                )
                .interpolationMethod(.monotone)
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.miBlue.opacity(0.22), Color.miBlue.opacity(0.02)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                LineMark(
                    x: .value("Day", point.id),
                    y: .value("Words", point.words)
                )
                .interpolationMethod(.monotone)
                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                .foregroundStyle(Color.miBlue)

                if point.id == points.count - 1 {
                    PointMark(
                        x: .value("Day", point.id),
                        y: .value("Words", point.words)
                    )
                    .symbolSize(90)
                    .foregroundStyle(Color.miBlue)
                }
            }
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(values: [0.0, top / 2, top]) { _ in
                    AxisGridLine().foregroundStyle(Color.miFill)
                }
            }
            .chartYScale(domain: 0.0...(top * 1.05))
            .chartXScale(domain: 0...max(points.count - 1, 1))
            .frame(height: 104)
            .padding(.top, 12)
            .mask(alignment: .leading) {
                GeometryReader { proxy in
                    Rectangle().frame(width: drawn ? proxy.size.width : 0)
                }
            }

            HStack {
                Text("4 weeks ago")
                Spacer()
                Text("Today")
            }
            .font(.mi(10, .heavy))
            .foregroundStyle(Color.miMuted)
            .padding(.top, 6)
        }
        .padding(18)
        .cardBorder(radius: 22)
        .onAppear {
            withAnimation(.easeOut(duration: 1.1).delay(0.3)) { drawn = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Words learned over the last 4 weeks: \(total)")
    }
}

// MARK: - Activity

private struct ActivityCard: View {
    /// Intensity per day, oldest first, Monday in the first column. -1 marks days still to come.
    let levels: [Int]

    private let days = ProfileView.weekdayInitials
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Activity")
                    .font(.mi(16, .black))
                    .foregroundStyle(Color.miInk)
                Spacer()
                Text("Last 5 weeks")
                    .font(.mi(12, .bold))
                    .foregroundStyle(Color.miMuted)
            }

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(days.indices, id: \.self) { index in
                    Text(days[index])
                        .font(.mi(10, .heavy))
                        .foregroundStyle(Color.miMuted)
                }
                ForEach(levels.indices, id: \.self) { index in
                    cell(levels[index])
                        .appearPop(delay: 0.2 + Double(index) * 0.012)
                }
            }

            HStack(spacing: 4) {
                Text("Less")
                ForEach(0..<4, id: \.self) { level in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(color(level))
                        .frame(width: 12, height: 12)
                }
                Text("More")
            }
            .font(.mi(11, .bold))
            .foregroundStyle(Color.miMuted)
        }
        .padding(18)
        .cardBorder(radius: 22)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Activity over the last 5 weeks")
    }

    @ViewBuilder
    private func cell(_ level: Int) -> some View {
        if level < 0 {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(Color.miDot, style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                .frame(height: 22)
        } else {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(color(level))
                .frame(height: 22)
        }
    }

    private func color(_ level: Int) -> Color {
        switch level {
        case 1: return .miBlueLight
        case 2: return .miBlueMid
        case 3: return .miBlue
        default: return Color(hex: 0xEEF2F5)
        }
    }
}

// MARK: - Settings

/// Native settings form, presented as a sheet from the profile.
struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var auth: AuthController
    @State private var showPaywall = false
    @State private var confirmReset = false
    @State private var showSignIn = false
    @State private var confirmSignOut = false
    @State private var confirmDelete = false

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Profile") {
                    TextField("First name", text: $model.name)
                        .textContentType(.givenName)
                        .autocorrectionDisabled()
                }

                Section {
                    if let user = auth.user {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(user.label)
                                .font(.mi(16, .heavy))
                            if let email = user.email, !email.isEmpty {
                                Text(email)
                                    .font(.mi(13, .semibold))
                                    .foregroundStyle(Color.miMuted)
                            }
                        }
                        Button("Sign out") { confirmSignOut = true }
                        Button("Delete my account", role: .destructive) { confirmDelete = true }
                    } else {
                        Button {
                            showSignIn = true
                        } label: {
                            Label("Sign in or create an account", systemImage: "person.crop.circle.badge.plus")
                        }
                    }
                } header: {
                    Text("Account")
                } footer: {
                    Text(auth.user == nil
                         ? "Without an account, your progress stays on this iPhone only."
                         : "Your progress is saved to your account and follows you to a new iPhone.")
                }

                Section("Learning") {
                    Picker("Daily goal", selection: $model.dailyMinutes) {
                        ForEach([5, 10, 15, 20], id: \.self) { minutes in
                            Text("\(minutes) min").tag(minutes)
                        }
                    }
                }

                Section("Reminders") {
                    Toggle("Daily reminder", isOn: $model.remindersEnabled)
                    if model.remindersEnabled {
                        DatePicker("Time", selection: $model.reminderTime, displayedComponents: .hourAndMinute)
                    }
                }

                Section("Feel") {
                    Toggle("Haptics", isOn: $model.hapticsEnabled)
                    Toggle("Sound", isOn: $model.soundEnabled)
                }

                Section {
                    if model.isPremium {
                        LabeledContent {
                            Text("Active")
                        } label: {
                            Label("Micabo Premium", systemImage: "crown.fill")
                        }
                        Link("Manage subscription", destination: URL(string: "https://apps.apple.com/account/subscriptions")!)
                    } else {
                        Button {
                            showPaywall = true
                        } label: {
                            Label("Micabo Premium", systemImage: "crown.fill")
                        }
                    }
                }

                Section {
                    Button("Restart onboarding", role: .destructive) {
                        confirmReset = true
                    }
                } footer: {
                    Text("Micabo \(version)")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.bold)
                }
            }
            .animation(.default, value: model.remindersEnabled)
        }
        .onChange(of: model.remindersEnabled) { _, enabled in
            Haptics.selection()
            if enabled {
                scheduleReminder()
            } else {
                Reminders.disable()
            }
        }
        .onChange(of: model.reminderTime) { _, _ in
            if model.remindersEnabled { scheduleReminder() }
        }
        .onChange(of: model.hapticsEnabled) { _, _ in Haptics.selection() }
        .sheet(isPresented: $showSignIn) {
            SignInView(title: String(localized: "Save your progress"), subtitle: String(localized: "Sign in to keep your lessons and your streak on every device."))
        }
        .confirmationDialog("Sign out?", isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button("Sign out") {
                Task { await auth.signOut() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your progress stays on this iPhone and on your account.")
        }
        .alert("Delete your account?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) {
                Task { _ = await auth.deleteAccount() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently deletes your Micabo account and everything saved to it. It cannot be undone.")
        }
        .confirmationDialog("Restart onboarding?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Restart", role: .destructive) {
                dismiss()
                model.resetOnboarding()
            }
            Button("Cancel", role: .cancel) {}
        }
        .fullScreenCover(isPresented: $showPaywall) {
            PaywallView { showPaywall = false }
        }
    }

    private func scheduleReminder() {
        Task { @MainActor in
            let granted = await Reminders.enable(at: model.reminderTime, name: model.displayName, minutes: model.dailyMinutes)
            if !granted { model.remindersEnabled = false }
        }
    }
}

#Preview {
    ProfileView().environmentObject(AppModel())
}
