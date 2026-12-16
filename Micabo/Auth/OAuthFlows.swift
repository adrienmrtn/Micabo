import AuthenticationServices
import CryptoKit
import Foundation
import SwiftUI
import UIKit

/// Where a provider or an email link sends the learner back. The scheme is declared in
/// `Micabo-Info.plist` and must be listed in Supabase's redirect URLs.
enum AuthRedirect {
    static let scheme = "micabo"
    static let host = "auth-callback"

    static var url: URL {
        URL(string: "\(scheme)://\(host)")!
    }
}

/// The verifier and challenge of a PKCE flow. The verifier never leaves the device, so a
/// return code intercepted on the way back is useless.
struct PKCEPair {
    let verifier: String
    let challenge: String

    init() {
        var bytes = [UInt8](repeating: 0, count: 64)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        verifier = Data(bytes).base64URLEncodedString()
        challenge = Data(SHA256.hash(data: Data(verifier.utf8))).base64URLEncodedString()
    }
}

extension Data {
    func base64URLEncodedString() -> String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

/// The single-use number of an Apple sign-in: sent hashed to Apple, which copies it into the
/// token it signs, and in clear to Supabase, which compares.
struct AppleNonce {
    let raw: String
    let hashed: String

    init() {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        raw = Data(bytes).base64URLEncodedString()
        hashed = SHA256.hash(data: Data(raw.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

/// Nonces sent and not yet returned, found again by their hash. One tap can produce two
/// returns from Apple; reading the hash from the token keeps each answer with its own nonce.
struct AppleNonceLedger {
    private var pending: [AppleNonce] = []

    mutating func issue() -> String {
        let nonce = AppleNonce()
        pending.append(nonce)
        if pending.count > 8 {
            pending.removeFirst(pending.count - 8)
        }
        return nonce.hashed
    }

    mutating func redeem(hashed: String) -> String? {
        guard let index = pending.firstIndex(where: { $0.hashed == hashed }) else { return nil }
        return pending.remove(at: index).raw
    }
}

/// Reads the `nonce` field of Apple's identity token without verifying it: Supabase verifies
/// the signature, this only picks which of our own nonces to present.
enum AppleIdentityToken {
    static func nonce(in token: String) -> String? {
        let parts = token.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3 else { return nil }
        var base64 = parts[1]
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        base64 += String(repeating: "=", count: (4 - base64.count % 4) % 4)
        guard let data = Data(base64Encoded: base64),
              let payload = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return payload["nonce"] as? String
    }
}

/// The key window, on which the system sheets are presented.
enum AuthPresentation {
    @MainActor
    static func anchor() -> ASPresentationAnchor {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let windows = scenes.flatMap { $0.windows }
        return windows.first(where: { $0.isKeyWindow }) ?? windows.first ?? ASPresentationAnchor()
    }
}

/// Sign-in through a web page, for providers without a native path (Google).
/// The page opens in an isolated Safari: the app never sees the password.
@MainActor
final class OAuthWebFlow: NSObject, ASWebAuthenticationPresentationContextProviding {
    private var webSession: ASWebAuthenticationSession?

    /// Opens the provider's page and returns the authorisation code of the return.
    func authorize(provider: String) async throws -> (code: String, verifier: String) {
        let pkce = PKCEPair()
        guard let url = SupabaseClient.shared.authorizeURL(
            provider: provider,
            redirectTo: AuthRedirect.url,
            challenge: pkce.challenge
        ) else {
            throw AuthError.invalidResponse
        }

        let code: String = try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(url: url, callbackURLScheme: AuthRedirect.scheme) { callback, error in
                if let error {
                    let cancelled = (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin
                    continuation.resume(throwing: cancelled ? AuthError.cancelled : AuthError.server(error.localizedDescription))
                    return
                }
                guard let callback,
                      let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems else {
                    continuation.resume(throwing: AuthError.invalidResponse)
                    return
                }
                if let description = items.first(where: { $0.name == "error_description" })?.value {
                    continuation.resume(throwing: AuthError.server(description.replacingOccurrences(of: "+", with: " ")))
                    return
                }
                guard let code = items.first(where: { $0.name == "code" })?.value else {
                    continuation.resume(throwing: AuthError.invalidResponse)
                    return
                }
                continuation.resume(returning: code)
            }
            session.presentationContextProvider = self
            // Lets someone already signed in to Google in Safari skip retyping the password.
            session.prefersEphemeralWebBrowserSession = false
            webSession = session
            session.start()
        }
        return (code, pkce.verifier)
    }

    nonisolated func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        MainActor.assumeIsolated { AuthPresentation.anchor() }
    }
}

/// One Apple request, from `performRequests` to its answer. It is both delegate and window
/// provider, and `AuthController` holds it until Apple has answered.
///
/// Apple sometimes returns an unknown error (1000) at once and the real authorisation a few
/// seconds later: a success always wins, and the unknown error is only reported if nothing follows.
@MainActor
final class AppleSignInFlow: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    private let controller: ASAuthorizationController
    private let completion: (AppleSignInFlow, Result<ASAuthorization, Error>) -> Void
    private var finished = false
    private var pendingFailure: Task<Void, Never>?

    init(requests: [ASAuthorizationRequest], completion: @escaping (AppleSignInFlow, Result<ASAuthorization, Error>) -> Void) {
        controller = ASAuthorizationController(authorizationRequests: requests)
        self.completion = completion
        super.init()
        controller.delegate = self
        controller.presentationContextProvider = self
    }

    func start() {
        controller.performRequests()
    }

    nonisolated func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        Task { @MainActor in self.finish(.success(authorization)) }
    }

    nonisolated func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        Task { @MainActor in self.finish(.failure(error)) }
    }

    nonisolated func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        MainActor.assumeIsolated { AuthPresentation.anchor() }
    }

    private func finish(_ result: Result<ASAuthorization, Error>) {
        guard !finished else { return }
        switch result {
        case .success:
            pendingFailure?.cancel()
            pendingFailure = nil
            finished = true
            completion(self, result)
        case .failure(let error):
            if (error as? ASAuthorizationError)?.code == .unknown {
                guard pendingFailure == nil else { return }
                // Wait to see whether the real authorisation follows before reporting it.
                pendingFailure = Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 8_000_000_000)
                    guard !Task.isCancelled, !self.finished else { return }
                    self.finished = true
                    self.completion(self, result)
                }
            } else {
                pendingFailure?.cancel()
                pendingFailure = nil
                finished = true
                completion(self, result)
            }
        }
    }
}

/// Apple's own button, as its interface rules require. It only calls back; the request is
/// built and held by `AuthController`.
struct AppleSignInButton: UIViewRepresentable {
    var cornerRadius: CGFloat
    var action: () -> Void

    func makeUIView(context: Context) -> ASAuthorizationAppleIDButton {
        let button = ASAuthorizationAppleIDButton(authorizationButtonType: .continue, authorizationButtonStyle: .black)
        button.cornerRadius = cornerRadius
        button.addTarget(context.coordinator, action: #selector(Coordinator.tapped), for: .touchUpInside)
        button.setContentHuggingPriority(.defaultLow, for: .horizontal)
        button.setContentHuggingPriority(.defaultLow, for: .vertical)
        return button
    }

    func updateUIView(_ uiView: ASAuthorizationAppleIDButton, context: Context) {
        uiView.cornerRadius = cornerRadius
        context.coordinator.action = action
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(action: action)
    }

    final class Coordinator: NSObject {
        var action: () -> Void

        init(action: @escaping () -> Void) {
            self.action = action
        }

        @objc func tapped() {
            action()
        }
    }
}
