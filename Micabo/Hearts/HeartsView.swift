import SwiftUI

/// The hearts in the navigation bar and in the lesson header.
struct HeartsBadge: View {
    let count: Int
    let unlimited: Bool

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: count > 0 || unlimited ? "heart.fill" : "heart.slash.fill")
                .foregroundStyle(count > 0 || unlimited ? Color.miRed : Color.miMuted)
            if unlimited {
                Image(systemName: "infinity")
                    .font(.system(size: 13, weight: .black))
                    .foregroundStyle(Color.miInk)
            } else {
                Text("\(count)")
                    .font(.mi(15, .heavy))
                    .foregroundStyle(Color.miInk)
                    .contentTransition(.numericText())
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(unlimited ? String(localized: "Unlimited hearts") : String(localized: "\(count) hearts"))
    }
}

/// What hearts are, how many are left and when the next one comes back.
/// Free learners have three; Premium removes the limit.
struct HeartsView: View {
    /// True when the learner ran out in the middle of a lesson.
    let blocking: Bool
    let onClose: () -> Void
    /// Called when the lesson can go on: a heart came back, or the learner went Premium.
    var onUnlocked: (() -> Void)? = nil

    @EnvironmentObject private var model: AppModel
    @State private var showPaywall = false

    private var canGoOn: Bool { model.hasHearts }

    private var title: String {
        if model.isPremium { return String(localized: "Unlimited hearts") }
        if model.hearts == 0 { return String(localized: "You’re out of hearts") }
        return String(localized: "Your hearts")
    }

    private var message: String {
        if model.isPremium { return String(localized: "You’re Premium: mistakes never stop a lesson.") }
        if model.hearts == 0 { return String(localized: "Each mistake costs a heart. They come back one by one, or all at once with Premium.") }
        return String(localized: "Each mistake in a lesson costs a heart. With none left, lessons pause until one comes back.")
    }

    var body: some View {
        VStack(spacing: 0) {
            Mika(mood: model.hasHearts ? .happy : .oops, width: 120)
                .padding(.top, 28)

            HStack(spacing: 10) {
                if model.isPremium {
                    Image(systemName: "heart.fill")
                        .foregroundStyle(Color.miRed)
                    Image(systemName: "infinity")
                        .foregroundStyle(Color.miInk)
                } else {
                    ForEach(0..<AppModel.maxHearts, id: \.self) { index in
                        Image(systemName: "heart.fill")
                            .foregroundStyle(index < model.hearts ? Color.miRed : Color.miTrack)
                    }
                }
            }
            .font(.system(size: 34, weight: .bold))
            .padding(.top, 14)
            .accessibilityHidden(true)

            Text(title)
                .font(.mi(26, .black))
                .foregroundStyle(Color.miInk)
                .multilineTextAlignment(.center)
                .padding(.top, 16)

            Text(message)
                .font(.mi(15, .bold))
                .foregroundStyle(Color.miInk2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)

            if !model.isPremium {
                VStack(spacing: 10) {
                    if let next = model.nextHeartDate {
                        infoRow(icon: "clock.fill", tint: .miBlue) {
                            Text("Next heart in \(Text(next, style: .relative))")
                        }
                    }
                    infoRow(icon: "arrow.triangle.2.circlepath", tint: .miGreen) {
                        Text("Finish a review to win a heart back")
                    }
                }
                .padding(.top, 20)
            }

            Spacer(minLength: 16)

            VStack(spacing: 2) {
                if blocking && canGoOn {
                    PrimaryButton(String(localized: "Continue the lesson")) { unlocked() }
                } else if !model.isPremium {
                    PrimaryButton(String(localized: "Get unlimited hearts"), icon: "crown.fill") {
                        showPaywall = true
                    }
                }
                LinkButton(blocking && !canGoOn ? String(localized: "Leave the lesson") : String(localized: "Close"), action: onClose)
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white)
        .task { model.refreshHearts() }
        .onChange(of: model.isPremium) { _, premium in
            if premium { unlocked() }
        }
        .fullScreenCover(isPresented: $showPaywall) {
            PaywallView { showPaywall = false }
        }
        .interactiveDismissDisabled(blocking)
    }

    private func unlocked() {
        if let onUnlocked {
            onUnlocked()
        } else {
            onClose()
        }
    }

    private func infoRow<Label: View>(icon: String, tint: Color, @ViewBuilder label: () -> Label) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(tint, in: Circle())
            label()
                .font(.mi(15, .heavy))
                .foregroundStyle(Color.miInk)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Color.miFill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

#Preview {
    HeartsView(blocking: true) {}
        .environmentObject(AppModel())
        .environmentObject(Store())
        .environmentObject(AuthController())
}
