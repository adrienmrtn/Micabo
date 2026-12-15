import SwiftUI
import Charts

/// Profile tab: streak, words learned and recent activity. All figures are placeholders.
struct ProfileView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    header
                    StreakCard(streak: model.streak)
                        .appearUp(delay: 0.05)
                    WordsLearnedCard()
                        .appearUp(delay: 0.12)
                    ActivityCard()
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
                Text("HSK 1 · Chapter 3 of 8")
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

    private let days = ["M", "T", "W", "T", "F", "S", "S"]
    /// Index of today in the week (placeholder: Friday).
    private let today = 4

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(Color.miOrange)
                    .symbolEffect(.bounce, value: streak)
                Text("\(streak)-day streak")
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
        let done = index < today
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
    private struct Point: Identifiable {
        let id: Int
        let words: Double
    }

    /// Placeholder series: cumulative words over the last 4 weeks.
    private let points: [Point] = {
        let heights: [Double] = [
            88.0, 84.4, 82.7, 82.7, 78.2, 75.6, 75.6, 75.6, 70.2, 66.7, 63.1, 63.1, 60.4, 56.0,
            51.6, 48.9, 43.6, 40.9, 37.3, 33.8, 29.3, 25.8, 24.0, 19.6, 16.0, 14.2, 11.6, 11.6
        ]
        return heights.enumerated().map { index, y in
            Point(id: index, words: ((88 - y) / 76.4 * 86).rounded())
        }
    }()

    @State private var drawn = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Words learned")
                    .font(.mi(16, .black))
                    .foregroundStyle(Color.miInk)
                Spacer()
                Text("86")
                    .font(.mi(22, .black))
                    .foregroundStyle(Color.miBlue)
            }
            Text("+52 in the last 2 weeks")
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
                AxisMarks(values: [0.0, 45.0, 90.0]) { _ in
                    AxisGridLine().foregroundStyle(Color.miFill)
                }
            }
            .chartYScale(domain: 0.0...96.0)
            .chartXScale(domain: 0...(points.count - 1))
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
        .accessibilityLabel("Words learned over the last 4 weeks, rising to 86")
    }
}

// MARK: - Activity

private struct ActivityCard: View {
    /// Placeholder intensity per day, oldest first. -1 marks days still to come.
    private let levels = [
        1, 0, 2, 1, 0, 0, 2,
        1, 3, 0, 2, 1, 0, 1,
        2, 1, 0, 0, 2, 3, 2,
        2, 3, 2, 1, 2, 3, 2,
        3, 2, 2, 3, 2, -1, -1
    ]

    private let days = ["M", "T", "W", "T", "F", "S", "S"]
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
    @State private var showPaywall = false
    @State private var confirmReset = false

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
                    Button {
                        showPaywall = true
                    } label: {
                        Label("Micabo Premium", systemImage: "crown.fill")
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
