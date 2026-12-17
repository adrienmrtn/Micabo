import SwiftUI

/// Premium screen. Prices, the free trial and the purchase come from the App Store (`Store`).
struct PaywallView: View {
    enum Plan {
        case yearly, weekly

        var productID: String {
            switch self {
            case .yearly: Store.yearlyID
            case .weekly: Store.weeklyID
            }
        }
    }

    let onClose: () -> Void

    @EnvironmentObject private var store: Store
    @EnvironmentObject private var auth: AuthController

    @State private var plan: Plan = .yearly
    @State private var isWorking = false
    @State private var message: String?

    private let pricePlaceholder = "—"

    private var trial: String? { store.trial(plan.productID) }

    private var buttonTitle: String {
        if let trial { return String(localized: "Try \(trial) free") }
        return String(localized: "Continue")
    }

    /// What will be charged and when, as the App Store requires next to the button.
    private var terms: String {
        guard let price = store.price(plan.productID) else {
            return store.catalog == .unavailable
                ? String(localized: "Prices could not be loaded. Check your connection.")
                : String(localized: "Loading prices…")
        }
        if let trial {
            return plan == .yearly
                ? String(localized: "\(trial) free, then \(price) per year. Renews until cancelled.")
                : String(localized: "\(trial) free, then \(price) per week. Renews until cancelled.")
        }
        return plan == .yearly
            ? String(localized: "\(price) per year. Renews until cancelled.")
            : String(localized: "\(price) per week. Renews until cancelled.")
    }

    private var yearlyDetail: String {
        if let perMonth = store.yearlyPerMonth {
            return String(localized: "\(perMonth) per month, billed yearly")
        }
        return String(localized: "Billed yearly")
    }

    private func purchase() {
        guard !isWorking else { return }
        isWorking = true
        message = nil
        Task {
            let outcome = await store.buy(plan.productID, account: auth.session?.user.id)
            isWorking = false
            switch outcome {
            case .purchased:
                Haptics.success()
                onClose()
            case .cancelled:
                break
            case .pending:
                message = String(localized: "Your purchase is waiting for approval. Premium will open as soon as it is confirmed.")
            case .failed(let reason):
                message = reason
            }
        }
    }

    private func restore() {
        guard !isWorking else { return }
        isWorking = true
        message = nil
        Task {
            let found = await store.restore()
            isWorking = false
            if found {
                Haptics.success()
                onClose()
            } else {
                message = String(localized: "No Premium subscription was found on this Apple account.")
            }
        }
    }

    private let features = [
        String(localized: "Every chapter, from HSK 1 to HSK 3"),
        String(localized: "Unlimited hearts: mistakes never stop you"),
        String(localized: "Trace every character you learn"),
        String(localized: "Lessons offline")
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                hero

                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(features.enumerated()), id: \.offset) { index, feature in
                        HStack(spacing: 12) {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .black))
                                .foregroundStyle(Color.miGreenDark)
                                .frame(width: 24, height: 24)
                                .background(Color.miGreenSoft, in: Circle())
                            Text(feature)
                                .font(.mi(15, .heavy))
                                .foregroundStyle(Color.miInk)
                        }
                        .appearUp(delay: 0.15 + Double(index) * 0.07)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 22)

                VStack(spacing: 12) {
                    planCard(.yearly, title: String(localized: "Yearly"), detail: yearlyDetail, badge: String(localized: "Best value"))
                    planCard(.weekly, title: String(localized: "Weekly"), detail: String(localized: "Cancel anytime"), badge: nil)
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)

                if let message {
                    Text(message)
                        .font(.mi(14, .bold))
                        .foregroundStyle(Color.miInk)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(Color.miYellowSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .padding(.horizontal, 24)
                        .padding(.top, 16)
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .ignoresSafeArea(edges: .top)
        .background(Color.white)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 2) {
                Text(terms)
                    .font(.mi(13, .heavy))
                    .foregroundStyle(Color.miInk2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 8)
                PrimaryButton(buttonTitle, action: purchase)
                    .disabled(isWorking || store.price(plan.productID) == nil)
                    .overlay {
                        if isWorking { ProgressView().tint(.white) }
                    }
                LinkButton(String(localized: "Continue for free"), action: onClose)
                HStack(spacing: 4) {
                    Text("Cancel anytime in your App Store settings ·")
                    Button("Restore", action: restore)
                        .foregroundStyle(Color.miBlue)
                        .disabled(isWorking)
                }
                .font(.mi(12, .bold))
                .foregroundStyle(Color.miMuted)
                Text("[Terms](https://micabo.app/terms) · [Privacy Policy](https://micabo.app/privacy)")
                    .font(.mi(12, .bold))
                    .foregroundStyle(Color.miMuted)
                    .tint(.miBlue)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 12)
            .background(Color.white)
        }
        .task {
            await store.refresh()
            if store.isPremium {
                onClose()
                return
            }
            await store.load()
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "crown.fill").font(.system(size: 11))
                    Text("Micabo Premium").font(.mi(12, .black))
                }
                .foregroundStyle(Color.miInk)
                .padding(.horizontal, 10)
                .frame(height: 28)
                .background(Color.miYellow, in: Capsule())

                Spacer()

                IconButton(systemName: "xmark", iconSize: 18, foreground: .white, label: String(localized: "Close"), action: onClose)
            }

            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Go all the way to HSK 3")
                        .font(.mi(28, .black))
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Unlock every chapter, at your pace")
                        .font(.mi(15, .bold))
                        .opacity(0.9)
                }
                .foregroundStyle(.white)
                Spacer(minLength: 0)
                heroTiles
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 60)
        .padding(.bottom, 26)
        .background(
            Color.miBlue,
            in: UnevenRoundedRectangle(bottomLeadingRadius: 32, bottomTrailingRadius: 32, style: .continuous)
        )
    }

    private var heroTiles: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.white.opacity(0.25))
                .frame(width: 52, height: 52)
                .rotationEffect(.degrees(-12))
                .offset(x: -16, y: 4)
            HanziTile(character: "学", size: 52, background: .white, foreground: .miBlue)
                .rotationEffect(.degrees(8))
                .offset(x: 16, y: -16)
                .appearPop(delay: 0.2)
            HanziTile(character: "中", size: 52, background: .miYellow, foreground: .miInk)
                .offset(x: -2, y: 20)
                .appearPop(delay: 0.3)
        }
        .frame(width: 100, height: 104)
        .accessibilityHidden(true)
    }

    private func planCard(_ value: Plan, title: String, detail: String, badge: String?) -> some View {
        let selected = plan == value
        return Button {
            Haptics.selection()
            plan = value
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle().strokeBorder(selected ? Color.miBlue : Color.miLineStrong, lineWidth: 2)
                    if selected {
                        CheckMark(size: 24, color: .miBlue)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(width: 24, height: 24)

                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.mi(17, .black))
                        .foregroundStyle(Color.miInk)
                    Text(detail)
                        .font(.mi(13, .bold))
                        .foregroundStyle(Color.miInk2)
                }
                Spacer(minLength: 8)
                Text(store.price(value.productID) ?? pricePlaceholder)
                    .font(.mi(16, .black))
                    .foregroundStyle(Color.miInk)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 72)
            .background(selected ? Color.miBlueSoft : .white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(selected ? Color.miBlue : Color.miLine, lineWidth: selected ? 3 : 2)
            }
            .overlay(alignment: .topTrailing) {
                if let badge {
                    Text(badge)
                        .font(.mi(11, .black))
                        .textCase(.uppercase)
                        .foregroundStyle(Color.miInk)
                        .padding(.horizontal, 10)
                        .frame(height: 24)
                        .background(Color.miYellow, in: Capsule())
                        .offset(x: -14, y: -12)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.98, haptic: false))
        .animation(.miSnappy, value: selected)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

#Preview {
    PaywallView {}
        .environmentObject(Store())
        .environmentObject(AuthController())
}
