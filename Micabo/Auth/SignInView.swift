import SwiftUI

/// The sign-in controls: Apple, Google and an emailed link. Used by the login page, the
/// onboarding account step and Settings.
struct SignInPanel: View {
    @EnvironmentObject private var auth: AuthController
    @State private var email = ""
    @State private var password = ""
    @FocusState private var emailFocused: Bool

    private var isReviewer: Bool {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == AuthConfig.reviewAddress
    }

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

            HStack(spacing: 12) {
                Rectangle().fill(Color.miLine).frame(height: 1)
                Text("or")
                    .font(.mi(13, .bold))
                    .foregroundStyle(Color.miMuted)
                Rectangle().fill(Color.miLine).frame(height: 1)
            }
            .padding(.vertical, 4)

            TextField("Email address", text: $email)
                .font(.mi(17, .bold))
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.send)
                .focused($emailFocused)
                .padding(.horizontal, 18)
                .frame(height: 56)
                .background(Color.miFill, in: Capsule())
                .onSubmit { sendLink() }

            if isReviewer {
                SecureField("Password", text: $password)
                    .font(.mi(17, .bold))
                    .textContentType(.password)
                    .padding(.horizontal, 18)
                    .frame(height: 56)
                    .background(Color.miFill, in: Capsule())
                PrimaryButton(String(localized: "Sign in"), kind: .soft, icon: "arrow.right") {
                    emailFocused = false
                    Task { await auth.signIn(email: email, password: password) }
                }
                .disabled(password.isEmpty)
            } else {
                PrimaryButton(String(localized: "Email me a sign-in link"), kind: .soft, icon: "envelope.fill", action: sendLink)
                    .disabled(!AuthController.isValid(email: email))
            }

            if let address = auth.linkSentTo {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Color.miGreen, in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Check your inbox")
                            .font(.mi(15, .black))
                            .foregroundStyle(Color.miInk)
                        Text("We sent a link to \(address). Open it on this iPhone to sign in.")
                            .font(.mi(13, .semibold))
                            .foregroundStyle(Color.miInk2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(Color.miGreenSoft, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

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
        .animation(.miSnappy, value: auth.linkSentTo)
        .animation(.miSnappy, value: auth.errorMessage)
    }

    private func sendLink() {
        guard AuthController.isValid(email: email) else { return }
        emailFocused = false
        Task { await auth.sendMagicLink(to: email) }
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

/// The login page for someone who already has an account.
struct SignInView: View {
    var title = String(localized: "Welcome back!")
    var subtitle = String(localized: "Sign in to find your progress and your streak.")
    /// Called once a session is open.
    var onSignedIn: () -> Void = {}

    @EnvironmentObject private var auth: AuthController
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    Mika(mood: .happy, width: 120)
                        .padding(.top, 8)
                        .appearPop(delay: 0.05)
                    Text(title)
                        .font(.mi(28, .black))
                        .foregroundStyle(Color.miInk)
                        .multilineTextAlignment(.center)
                        .padding(.top, 10)
                        .appearUp(delay: 0.12)
                    Text(subtitle)
                        .font(.mi(15, .semibold))
                        .foregroundStyle(Color.miMuted)
                        .multilineTextAlignment(.center)
                        .padding(.top, 4)
                        .appearUp(delay: 0.16)

                    SignInPanel()
                        .padding(.top, 24)
                        .appearUp(delay: 0.22)

                    Text("By continuing you agree to our [Terms](https://micabo.app/terms) and [Privacy Policy](https://micabo.app/privacy).")
                        .font(.mi(12, .semibold))
                        .foregroundStyle(Color.miMuted2)
                        .tint(.miBlue)
                        .multilineTextAlignment(.center)
                        .padding(.top, 16)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .background(Color.white)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    IconButton(systemName: "xmark", label: String(localized: "Close")) { dismiss() }
                }
            }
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
