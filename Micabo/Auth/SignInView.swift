import SwiftUI

/// The sign-in controls: Apple and Google. Used by the login page, the
/// onboarding account step and Settings.
struct SignInPanel: View {
    @EnvironmentObject private var auth: AuthController

    var body: some View {
        VStack(spacing: 12) {
            AppleSignInButton(cornerRadius: 28) {
                auth.startAppleSignIn()
            }
            .frame(height: 56)
            .accessibilityLabel("Continue with Apple")

            Button {
                Task { await auth.signInWithGoogle() }
            } label: {
                HStack(spacing: 10) {
                    GoogleMark()
                        .frame(width: 20, height: 20)
                    Text("Continue with Google")
                        .font(.mi(17, .black))
                        .foregroundStyle(Color.miInk)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(.white, in: Capsule())
                .overlay { Capsule().strokeBorder(Color.miLine, lineWidth: 2) }
                .contentShape(Capsule())
            }
            .buttonStyle(PressableStyle())

            if let message = auth.errorMessage {
                Text(message)
                    .font(.mi(14, .bold))
                    .foregroundStyle(Color.miRedDeep)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .padding(12)
                    .background(Color.miRedSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .transition(.opacity)
            }
        }
        .disabled(auth.isWorking)
        .opacity(auth.isWorking ? 0.6 : 1)
        .overlay {
            if auth.isWorking {
                ProgressView()
                    .controlSize(.large)
                    .tint(.miBlue)
            }
        }
        .animation(.miSnappy, value: auth.isWorking)
        .animation(.miSnappy, value: auth.errorMessage)
    }
}

/// Google's four-colour "G", drawn as arcs so no image asset is needed.
struct GoogleMark: View {
    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let line = side * 0.22
            ZStack {
                // Clockwise from three o'clock; the gap at the top right is the opening of the G.
                arc(from: 0.0, to: 0.12, color: Color(hex: 0x4285F4), line: line)
                arc(from: 0.12, to: 0.37, color: Color(hex: 0x34A853), line: line)
                arc(from: 0.37, to: 0.55, color: Color(hex: 0xFBBC05), line: line)
                arc(from: 0.55, to: 0.88, color: Color(hex: 0xEA4335), line: line)
                Rectangle()
                    .fill(Color(hex: 0x4285F4))
                    .frame(width: side * 0.46, height: line)
                    .offset(x: side * 0.2)
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityHidden(true)
    }

    private func arc(from start: CGFloat, to end: CGFloat, color: Color, line: CGFloat) -> some View {
        Circle()
            .inset(by: line / 2)
            .trim(from: start, to: end)
            .stroke(color, style: StrokeStyle(lineWidth: line, lineCap: .butt))
    }
}

/// The blue sign-in layout: Mika in a white disc over the brand blue, the
/// headline, then a white panel that holds the actions.
struct SignInHero<Actions: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                HStack(alignment: .top) {
                    Text(verbatim: "你")
                    Spacer()
                    Text(verbatim: "好")
                }
                .font(.system(size: 140, weight: .black))
                .foregroundStyle(Color.white.opacity(0.1))
                .padding(.horizontal, -16)
                .frame(maxHeight: .infinity, alignment: .top)
                .accessibilityHidden(true)

                VStack(spacing: 20) {
                    ZStack {
                        Circle().fill(Color.white)
                        Mika(mood: .wink, width: 132)
                    }
                    .frame(width: 180, height: 180)
                    .appearPop(delay: 0.05)

                    Text(title)
                        .font(.mi(30, .black))
                        .foregroundStyle(Color.white)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                        .appearUp(delay: 0.12)
                }
                .padding(.horizontal, 28)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()

            VStack(spacing: 12) {
                Text(subtitle)
                    .font(.mi(16, .bold))
                    .foregroundStyle(Color.miInk2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 8)

                actions()

                Text("By continuing you agree to our [Terms](https://micabo.app/terms) and [Privacy Policy](https://micabo.app/privacy).")
                    .font(.mi(12, .semibold))
                    .foregroundStyle(Color.miMuted2)
                    .tint(.miBlue)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 24)
            .padding(.top, 28)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity)
            .background {
                UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32, style: .continuous)
                    .fill(Color.white)
                    .ignoresSafeArea(edges: .bottom)
            }
            .appearUp(delay: 0.18)
        }
        .background(Color.miBlue.ignoresSafeArea())
    }
}

/// The login page for someone who already has an account.
struct SignInView: View {
    var title = String(localized: "Welcome back!")
    var subtitle = String(localized: "Sign in to find your progress and your streak.")
    /// Called once a session is open.
    var onSignedIn: () -> Void = {}

    @EnvironmentObject private var auth: AuthController
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SignInHero(title: title, subtitle: subtitle) {
            SignInPanel()
        }
        .overlay(alignment: .topLeading) {
            IconButton(systemName: "xmark", foreground: .white, label: String(localized: "Close")) { dismiss() }
                .padding(.leading, 12)
                .padding(.top, 4)
        }
        .onChange(of: auth.session?.user.id) { _, signedIn in
            guard signedIn != nil else { return }
            onSignedIn()
            dismiss()
        }
        .onAppear {
            auth.errorMessage = nil
        }
    }
}
