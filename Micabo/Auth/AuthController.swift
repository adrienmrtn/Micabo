import AuthenticationServices
import Combine
import Foundation

/// Owns the session: opens it (Apple, Google, email link), keeps it fresh, closes it, and
/// keeps the learner's progress in step with their account.
@MainActor
final class AuthController: ObservableObject {
    @Published private(set) var session: AuthSession?
    @Published private(set) var isWorking = false
    /// An error to show under the sign-in buttons.
    @Published var errorMessage: String?
    /// The address a sign-in link was just sent to.
    @Published var linkSentTo: String?

    private let client = SupabaseClient.shared
    private var appleNonces = AppleNonceLedger()
    private var appleFlow: AppleSignInFlow?
    private var webFlow: OAuthWebFlow?
    private weak var model: AppModel?
    private var changes: AnyCancellable?
    private var lastPushed: ProgressSnapshot?
    private var refreshing: Task<AuthSession?, Never>?

    private static let verifiersKey = "auth.pendingVerifiers"

    var user: AuthUser? { session?.user }
    var isSignedIn: Bool { session != nil }

    init() {
        session = AuthTokenStore.load()
    }

    // MARK: Lifecycle

    /// Links the progress to sync. Called once at launch.
    func attach(_ model: AppModel) {
        self.model = model
        changes = model.objectWillChange
            .debounce(for: .seconds(4), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                Task { @MainActor in await self?.push() }
            }
    }

    /// At launch: renews the stored session if needed, then brings progress in step.
    func restore() async {
        guard session != nil else { return }
        _ = await validAccessToken()
        await sync()
    }

    /// A token that is good for at least a minute, or `nil` when signed out.
    func validAccessToken() async -> String? {
        guard let current = session else { return nil }
        guard current.isExpired else { return current.accessToken }
        if let refreshing { return await refreshing.value?.accessToken }

        let task = Task<AuthSession?, Never> { [client] in
            do {
                return try await client.refresh(refreshToken: current.refreshToken)
            } catch AuthError.sessionExpired {
                return nil
            } catch {
                // Offline or a server hiccup: keep the session, the next call tries again.
                return current
            }
        }
        refreshing = task
        let renewed = await task.value
        refreshing = nil

        if let renewed {
            if renewed != current { adopt(renewed) }
            return renewed.isExpired ? nil : renewed.accessToken
        }
        forget()
        errorMessage = AuthError.sessionExpired.errorDescription
        return nil
    }

    // MARK: Apple

    func startAppleSignIn() {
        guard !isWorking, appleFlow == nil else { return }
        errorMessage = nil
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = appleNonces.issue()
        let flow = AppleSignInFlow(requests: [request]) { [weak self] source, result in
            Task { @MainActor in
                guard let self else { return }
                if self.appleFlow === source { self.appleFlow = nil }
                await self.finishAppleSignIn(result)
            }
        }
        appleFlow = flow
        flow.start()
    }

    private func finishAppleSignIn(_ result: Result<ASAuthorization, Error>) async {
        await perform {
            switch result {
            case .failure(let error):
                if (error as? ASAuthorizationError)?.code == .canceled {
                    throw AuthError.cancelled
                }
                throw AuthError.server(String(localized: "Apple could not sign you in. Please try again."))
            case .success(let authorization):
                guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                      let data = credential.identityToken,
                      let token = String(data: data, encoding: .utf8) else {
                    throw AuthError.invalidResponse
                }
                let tokenNonce = AppleIdentityToken.nonce(in: token)
                let nonce = tokenNonce.flatMap { self.appleNonces.redeem(hashed: $0) }
                if tokenNonce != nil, nonce == nil {
                    throw AuthError.invalidResponse
                }
                var opened = try await self.client.signIn(idToken: token, provider: "apple", nonce: nonce)
                // Apple gives the name only on the very first authorisation: keep it now.
                let given = credential.fullName?.givenName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if (opened.user.displayName ?? "").isEmpty, !given.isEmpty {
                    opened.user.displayName = given
                }
                await self.adoptAccount(opened)
            }
        }
    }

    // MARK: Google

    func signInWithGoogle() async {
        await perform {
            let flow = OAuthWebFlow()
            self.webFlow = flow
            defer { self.webFlow = nil }
            let (code, verifier) = try await flow.authorize(provider: "google")
            let opened = try await self.client.exchange(code: code, verifier: verifier)
            await self.adoptAccount(opened)
        }
    }

    // MARK: Email

    static func isValid(email: String) -> Bool {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = trimmed.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, !trimmed.contains(" ") else { return false }
        let domain = parts[1].split(separator: ".", omittingEmptySubsequences: false)
        return domain.count >= 2 && domain.allSatisfy { !$0.isEmpty } && (domain.last?.count ?? 0) >= 2
    }

    /// Emails a sign-in link. Opening it on this iPhone comes back through `handle(callback:)`.
    func sendMagicLink(to email: String) async {
        let address = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard Self.isValid(email: address) else {
            errorMessage = String(localized: "That does not look like an email address.")
            return
        }
        linkSentTo = nil
        await perform {
            let pkce = PKCEPair()
            self.remember(verifier: pkce.verifier)
            try await self.client.sendMagicLink(email: address, redirectTo: AuthRedirect.url, challenge: pkce.challenge)
            self.linkSentTo = address
        }
    }

    func signIn(email: String, password: String) async {
        let address = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        await perform {
            let opened = try await self.client.signInWithPassword(email: address, password: password)
            await self.adoptAccount(opened)
        }
    }

    /// Handles `micabo://auth-callback…`, the return of an email link.
    func handle(callback url: URL) async {
        guard url.scheme == AuthRedirect.scheme else { return }
        var values: [String: String] = [:]
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        for item in components?.queryItems ?? [] {
            values[item.name] = item.value
        }
        // Some links carry their parameters after a # instead of a ?.
        if let fragment = components?.fragment, var parsed = URLComponents(string: "micabo://x") {
            parsed.percentEncodedQuery = fragment
            for item in parsed.queryItems ?? [] where values[item.name] == nil {
                values[item.name] = item.value
            }
        }

        await perform {
            if let code = values["code"] {
                let opened = try await self.exchange(code: code)
                await self.adoptAccount(opened)
            } else if let hash = values["token_hash"] {
                let opened = try await self.client.verify(tokenHash: hash, type: values["type"] ?? "magiclink")
                await self.adoptAccount(opened)
            } else if values["error_description"] != nil || values["error"] != nil {
                throw AuthError.linkExpired
            }
        }
    }

    /// Tries the verifiers of the links sent from this device, newest first.
    private func exchange(code: String) async throws -> AuthSession {
        let verifiers = (UserDefaults.standard.stringArray(forKey: Self.verifiersKey) ?? []).reversed()
        var failure: Error = AuthError.linkExpired
        for verifier in verifiers {
            do {
                let opened = try await client.exchange(code: code, verifier: verifier)
                UserDefaults.standard.removeObject(forKey: Self.verifiersKey)
                return opened
            } catch AuthError.network {
                throw AuthError.network
            } catch {
                failure = error
            }
        }
        throw failure
    }

    private func remember(verifier: String) {
        var stored = UserDefaults.standard.stringArray(forKey: Self.verifiersKey) ?? []
        stored.append(verifier)
        UserDefaults.standard.set(Array(stored.suffix(3)), forKey: Self.verifiersKey)
    }

    // MARK: Leaving

    /// Signs out. Progress stays on the device.
    func signOut() async {
        await push()
        if let token = session?.accessToken {
            await client.signOut(accessToken: token)
        }
        forget()
    }

    /// Deletes the account and its data on the server. Returns whether it worked.
    func deleteAccount() async -> Bool {
        guard let token = await validAccessToken() else { return false }
        isWorking = true
        defer { isWorking = false }
        do {
            try await client.deleteAccount(accessToken: token)
            forget()
            return true
        } catch {
            errorMessage = String(localized: "The account could not be deleted. Please try again.")
            return false
        }
    }

    // MARK: Progress

    /// Brings the device and the account together: merges what the account holds, then saves the result.
    func sync() async {
        guard let model, let userID = session?.user.id, let token = await validAccessToken() else { return }
        if let data = try? await client.loadProgress(userID: userID, accessToken: token),
           let remote = try? ProgressSnapshot.decoder.decode(ProgressSnapshot.self, from: data) {
            model.merge(remote)
        }
        await push()
    }

    private func push() async {
        guard let model, let userID = session?.user.id else { return }
        let snapshot = model.snapshot()
        guard snapshot != lastPushed, let token = await validAccessToken(),
              let data = try? ProgressSnapshot.encoder.encode(snapshot) else { return }
        do {
            try await client.saveProgress(data, userID: userID, accessToken: token)
            lastPushed = snapshot
        } catch {
            // Offline: the next change tries again.
        }
    }

    // MARK: Internals

    private func adoptAccount(_ opened: AuthSession) async {
        adopt(opened)
        linkSentTo = nil
        lastPushed = nil
        if let model, model.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           let name = opened.user.displayName?.split(separator: " ").first {
            model.name = String(name)
        }
        Haptics.success()
        await sync()
    }

    private func adopt(_ opened: AuthSession) {
        var kept = opened
        // A refresh does not send the name back: keep the one we already had.
        if (kept.user.displayName ?? "").isEmpty, session?.user.id == kept.user.id {
            kept.user.displayName = session?.user.displayName
        }
        session = kept
        AuthTokenStore.save(kept)
    }

    private func forget() {
        session = nil
        lastPushed = nil
        AuthTokenStore.clear()
    }

    private func perform(_ work: () async throws -> Void) async {
        guard !isWorking else { return }
        isWorking = true
        errorMessage = nil
        defer { isWorking = false }
        do {
            try await work()
        } catch let error as AuthError {
            errorMessage = error.errorDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
