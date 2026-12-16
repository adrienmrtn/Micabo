import Foundation

/// Talks to Supabase over plain HTTP: the auth server (GoTrue) and the one table the app uses.
/// No SDK: it is a handful of calls.
struct SupabaseClient {
    static let shared = SupabaseClient()

    private let session: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 60
        configuration.waitsForConnectivity = true
        return URLSession(configuration: configuration)
    }()

    // MARK: Sign in

    /// Opens a session from an identity token already obtained: the native Apple path.
    func signIn(idToken: String, provider: String, nonce: String?) async throws -> AuthSession {
        var body: [String: Any] = ["provider": provider, "id_token": idToken]
        if let nonce { body["nonce"] = nonce }
        return try decodeSession(try await auth("token", query: ["grant_type": "id_token"], body: body))
    }

    /// Second half of the PKCE flow: trades the code of an OAuth or email-link return for a session.
    func exchange(code: String, verifier: String) async throws -> AuthSession {
        let payload = try await auth("token", query: ["grant_type": "pkce"], body: [
            "auth_code": code,
            "code_verifier": verifier
        ])
        return try decodeSession(payload)
    }

    func signInWithPassword(email: String, password: String) async throws -> AuthSession {
        let payload = try await auth("token", query: ["grant_type": "password"], body: [
            "email": email,
            "password": password
        ])
        return try decodeSession(payload)
    }

    /// Emails a sign-in link that comes back to `micabo://auth-callback`.
    func sendMagicLink(email: String, redirectTo: URL, challenge: String) async throws {
        _ = try await auth(
            "otp",
            query: ["redirect_to": redirectTo.absoluteString],
            body: [
                "email": email,
                "create_user": true,
                "code_challenge": challenge,
                "code_challenge_method": "s256"
            ]
        )
    }

    /// The other shape an email link can take, when it carries a token hash instead of a code.
    func verify(tokenHash: String, type: String) async throws -> AuthSession {
        try decodeSession(try await auth("verify", body: ["token_hash": tokenHash, "type": type]))
    }

    /// The provider's authorisation page, as Supabase expects it.
    func authorizeURL(provider: String, redirectTo: URL, challenge: String) -> URL? {
        guard var components = URLComponents(string: AuthConfig.url + "/auth/v1/authorize") else { return nil }
        components.queryItems = [
            URLQueryItem(name: "provider", value: provider),
            URLQueryItem(name: "redirect_to", value: redirectTo.absoluteString),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "code_challenge_method", value: "s256")
        ]
        return components.url
    }

    func refresh(refreshToken: String) async throws -> AuthSession {
        do {
            let payload = try await auth("token", query: ["grant_type": "refresh_token"], body: ["refresh_token": refreshToken])
            return try decodeSession(payload)
        } catch AuthError.invalidCredentials {
            throw AuthError.sessionExpired
        }
    }

    func signOut(accessToken: String) async {
        _ = try? await auth("logout", body: [:], accessToken: accessToken)
    }

    // MARK: Data

    /// The progress snapshot saved for this account, or `nil` if there is none yet.
    func loadProgress(userID: UUID, accessToken: String) async throws -> Data? {
        guard var components = URLComponents(string: AuthConfig.url + "/rest/v1/" + AuthConfig.progressTable) else {
            throw AuthError.invalidResponse
        }
        components.queryItems = [
            URLQueryItem(name: "select", value: "data"),
            URLQueryItem(name: "user_id", value: "eq." + userID.uuidString.lowercased())
        ]
        guard let url = components.url else { throw AuthError.invalidResponse }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        let (data, status) = try await send(request, accessToken: accessToken)
        guard (200..<300).contains(status) else { throw AuthError.invalidResponse }
        guard let rows = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
              let stored = rows.first?["data"] else {
            return nil
        }
        return try? JSONSerialization.data(withJSONObject: stored)
    }

    /// Writes the snapshot over the one saved for this account.
    func saveProgress(_ snapshot: Data, userID: UUID, accessToken: String) async throws {
        guard let url = URL(string: AuthConfig.url + "/rest/v1/" + AuthConfig.progressTable + "?on_conflict=user_id"),
              let object = try? JSONSerialization.jsonObject(with: snapshot) else {
            throw AuthError.invalidResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("resolution=merge-duplicates,return=minimal", forHTTPHeaderField: "Prefer")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "user_id": userID.uuidString.lowercased(),
            "data": object,
            "updated_at": ISO8601DateFormatter().string(from: Date())
        ])
        let (_, status) = try await send(request, accessToken: accessToken)
        guard (200..<300).contains(status) else { throw AuthError.invalidResponse }
    }

    /// Deletes the signed-in account and everything attached to it.
    func deleteAccount(accessToken: String) async throws {
        guard let url = URL(string: AuthConfig.url + "/rest/v1/rpc/delete_own_account") else {
            throw AuthError.invalidResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = Data("{}".utf8)
        let (_, status) = try await send(request, accessToken: accessToken)
        guard (200..<300).contains(status) else { throw AuthError.invalidResponse }
    }

    // MARK: Transport

    private func send(_ original: URLRequest, accessToken: String?) async throws -> (Data, Int) {
        var request = original
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(AuthConfig.publicKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(accessToken ?? AuthConfig.publicKey)", forHTTPHeaderField: "Authorization")
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
            return (data, http.statusCode)
        } catch let error as AuthError {
            throw error
        } catch {
            throw AuthError.network
        }
    }

    private func auth(
        _ path: String,
        query: [String: String] = [:],
        body: [String: Any],
        accessToken: String? = nil
    ) async throws -> [String: Any] {
        guard var components = URLComponents(string: AuthConfig.url + "/auth/v1/" + path) else {
            throw AuthError.invalidResponse
        }
        if !query.isEmpty {
            components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        guard let url = components.url else { throw AuthError.invalidResponse }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, status) = try await send(request, accessToken: accessToken)
        let payload = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        guard (200..<300).contains(status) else {
            throw Self.error(status: status, payload: payload)
        }
        return payload
    }

    private func decodeSession(_ payload: [String: Any]) throws -> AuthSession {
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let response = try? JSONDecoder().decode(AuthTokenResponse.self, from: data) else {
            throw AuthError.invalidResponse
        }
        return response.session()
    }

    /// GoTrue names its refusals: the code is read, not the sentence, which can change.
    static func error(status: Int, payload: [String: Any]) -> AuthError {
        let code = (payload["error_code"] as? String) ?? (payload["error"] as? String) ?? ""
        let message = (payload["msg"] as? String)
            ?? (payload["error_description"] as? String)
            ?? (payload["message"] as? String)
            ?? String(localized: "The server answered with an error (\(status)).")

        switch code {
        case "refresh_token_not_found", "refresh_token_already_used", "session_not_found", "session_expired", "user_not_found":
            return .sessionExpired
        case "invalid_credentials", "invalid_grant":
            return .invalidCredentials
        case "email_not_confirmed":
            return .emailNotConfirmed
        case "over_email_send_rate_limit", "over_request_rate_limit":
            return .rateLimited
        case "otp_expired", "flow_state_expired", "flow_state_not_found", "bad_code_verifier":
            return .linkExpired
        default:
            let lowered = message.lowercased()
            if lowered.contains("provider is not enabled") || lowered.contains("unsupported provider") {
                return .providerNotEnabled
            }
            if status == 429 || lowered.contains("for security purposes") {
                return .rateLimited
            }
            if lowered.contains("invalid or has expired") {
                return .linkExpired
            }
            return .server(message)
        }
    }
}
