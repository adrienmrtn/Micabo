import Foundation

/// Where accounts live: the Supabase project the previous Micabo app already used, so
/// existing accounts keep working. The key is the public one; it ships in every binary.
enum AuthConfig {
    static let url = "https://khuzodsrznanzhwlbjbx.supabase.co"
    static let publicKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImtodXpvZHNyem5hbnpod2xiamJ4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODU5NDg1MzIsImV4cCI6MjEwMTUyNDUzMn0.-PBadJI6rdYgoHisEfP54CN126IiT9DNIXR4J-vNYLw"
    /// The table that holds one progress snapshot per account.
    static let progressTable = "micabo_progress"
    /// The address App Review signs in with: it gets a password field instead of a link.
    static let reviewAddress = "review@apple.com"
}

/// The signed-in person, reduced to what the app shows.
struct AuthUser: Codable, Equatable, Identifiable {
    let id: UUID
    var email: String?
    var displayName: String?

    /// Name if we have one, else the left part of the address.
    var label: String {
        if let name = displayName?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty { return name }
        if let email, !email.isEmpty {
            return email.split(separator: "@").first.map(String.init) ?? email
        }
        return String(localized: "Learner")
    }

    private enum CodingKeys: String, CodingKey {
        case id, email, userMetadata = "user_metadata"
    }

    private struct Metadata: Decodable {
        var fullName: String?
        var name: String?
        var displayName: String?

        private enum CodingKeys: String, CodingKey {
            case fullName = "full_name", name, displayName = "display_name"
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            fullName = try? container.decodeIfPresent(String.self, forKey: .fullName)
            name = try? container.decodeIfPresent(String.self, forKey: .name)
            displayName = try? container.decodeIfPresent(String.self, forKey: .displayName)
        }
    }

    init(id: UUID, email: String?, displayName: String?) {
        self.id = id
        self.email = email
        self.displayName = displayName
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawID = try container.decode(String.self, forKey: .id)
        guard let id = UUID(uuidString: rawID) else { throw AuthError.invalidResponse }
        self.id = id
        email = try? container.decodeIfPresent(String.self, forKey: .email)
        // Apple sends `full_name`, Google `name`, an email sign-up nothing at all.
        let metadata = try? container.decodeIfPresent(Metadata.self, forKey: .userMetadata)
        let names = [metadata?.fullName, metadata?.name, metadata?.displayName]
        displayName = names
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id.uuidString, forKey: .id)
        try container.encodeIfPresent(email, forKey: .email)
    }
}

/// An open session: both tokens and when the first one expires.
struct AuthSession: Codable, Equatable {
    var accessToken: String
    var refreshToken: String
    var expiresAt: Date
    var user: AuthUser

    /// Renewed a minute early, so a token never expires during the call it authorises.
    var isExpired: Bool {
        Date().addingTimeInterval(60) >= expiresAt
    }
}

/// What Supabase returns when a session opens.
struct AuthTokenResponse: Decodable {
    let accessToken: String
    let refreshToken: String
    let expiresIn: Double
    let user: AuthUser

    private enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
        case user
    }

    func session(now: Date = Date()) -> AuthSession {
        AuthSession(accessToken: accessToken, refreshToken: refreshToken, expiresAt: now.addingTimeInterval(expiresIn), user: user)
    }
}

/// Sign-in failures, worded for the learner.
enum AuthError: LocalizedError, Equatable {
    case network
    case invalidResponse
    case invalidCredentials
    case emailNotConfirmed
    case providerNotEnabled
    case sessionExpired
    case cancelled
    /// An error Apple returns at once and that a real authorisation usually follows.
    case transient
    case rateLimited
    case linkExpired
    case server(String)

    var errorDescription: String? {
        switch self {
        case .network: return String(localized: "No connection. Check your network and try again.")
        case .invalidResponse: return String(localized: "Something went wrong on our side. Please try again.")
        case .invalidCredentials: return String(localized: "That email or password is not right.")
        case .emailNotConfirmed: return String(localized: "Open the link we emailed you to confirm your address first.")
        case .providerNotEnabled: return String(localized: "This way of signing in is not available right now.")
        case .sessionExpired: return String(localized: "Your session has ended. Please sign in again.")
        case .cancelled, .transient: return nil
        case .rateLimited: return String(localized: "Please wait a minute before asking for another link.")
        case .linkExpired: return String(localized: "That link has expired or was already used. Ask for a new one.")
        case .server(let message): return message
        }
    }
}
