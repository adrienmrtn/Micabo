import SwiftUI

/// Premium screen. Prices are placeholders: wire the two plans to StoreKit products.
struct PaywallView: View {
    enum Plan { case yearly, monthly }

    let onClose: () -> Void

    @State private var plan: Plan = .yearly

    /// Placeholder until StoreKit provides localized prices.
    private let pricePlaceholder = "—"

    private let features = [
        "Every chapter, from HSK 1 to HSK 3",
        "Unlimited reviews and checkpoints",
        "Trace every character you learn",
        "Lessons offline"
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
                    planCard(.yearly, title: "Yearly", detail: "\(pricePlaceholder) per month, billed yearly", badge: "Best value")
                    planCard(.monthly, title: "Monthly", detail: "Cancel anytime", badge: nil)
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .ignoresSafeArea(edges: .top)
        .background(Color.white)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 2) {
                PrimaryButton("Continue") {
                    // Placeholder: start the purchase for `plan` here.
                    Haptics.success()
                    onClose()
                }
                LinkButton("Continue for free", action: onClose)
                HStack(spacing: 4) {
                    Text("Cancel anytime in your App Store settings ·")
                    Button("Restore") {
                        // Placeholder: AppStore.sync()
                        Haptics.tap()
                    }
                    .foregroundStyle(Color.miBlue)
                }
                .font(.mi(12, .bold))
                .foregroundStyle(Color.miMuted)
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 12)
            .background(Color.white)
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

                IconButton(systemName: "xmark", iconSize: 18, foreground: .white, label: "Close", action: onClose)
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
                Text(pricePlaceholder)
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
}
