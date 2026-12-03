import Foundation

/// Client minimal de l'API Zendesk (anonyme) pour soumettre la demande
/// « Snapstreaks Restore » de Snapchat. Pas de compte, pas de clé :
/// l'endpoint `/api/v2/requests` accepte les soumissions anonymes.
final class ZendeskClient {
    static let shared = ZendeskClient()

    private let session: URLSession
    private let baseURL = URL(string: AppConstants.zendeskBaseURL)!

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.waitsForConnectivity = true
        config.httpAdditionalHeaders = [
            "Accept": "application/json",
            "Content-Type": "application/json",
        ]
        self.session = URLSession(configuration: config)
    }

    enum ZendeskError: Error, LocalizedError {
        case network(String)
        case http(Int, String)
        case decoding

        var errorDescription: String? {
            switch self {
            case .network(let detail):
                return String(localized: "state.error.network") + " " + detail
            case .http(let code, let detail):
                return String(format: String(localized: "state.error.server"), code) + (detail.isEmpty ? "" : " — " + detail)
            case .decoding:
                return String(localized: "state.error.invalid")
            }
        }
    }

    // MARK: - CSRF token

    /// Récupère l'`authenticity_token` (fourni même pour un visiteur anonyme)
    /// et le renvoie pour être inclus dans l'en-tête `X-CSRF-Token`.
    func fetchCSRFToken() async throws -> String {
        let url = baseURL.appendingPathComponent("api/v2/users/me.json")
        let (data, response) = try await session.data(for: makeRequest(url: url, method: "GET"))
        guard let http = response as? HTTPURLResponse else { throw ZendeskError.network("no response") }
        guard (200..<300).contains(http.statusCode) else {
            throw ZendeskError.http(http.statusCode, decodeErrorMessage(data))
        }
        let payload = try JSONDecoder().decode(CSRFPayload.self, from: data)
        return payload.user.authenticityToken
    }

    private struct CSRFPayload: Codable {
        let user: CSRFUser
    }
    private struct CSRFUser: Codable {
        let authenticityToken: String

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            authenticityToken = try container.decode(String.self, forKey: .authenticityToken)
        }

        enum CodingKeys: String, CodingKey {
            case authenticityToken = "authenticity_token"
        }
    }

    // MARK: - Soumission

    /// Soumet la demande complète à l'API Zendesk.
    func submit(
        profile: Profile,
        chatType: ChatType,
        friendUsername: String,
        groupName: String
    ) async throws -> TicketResult {
        let token = try await fetchCSRFToken()

        var customFields: [[String: Any]] = [
            ["id": AppConstants.fieldUsername, "value": profile.username],
            ["id": AppConstants.fieldAccountEmail, "value": profile.accountEmail],
            ["id": AppConstants.fieldMobile, "value": profile.mobile],
            ["id": AppConstants.fieldChatType, "value": [chatType.chatTypeTag]],
        ]

        if chatType == .individual {
            customFields.append(["id": AppConstants.fieldFriendUsername, "value": friendUsername])
        } else {
            customFields.append(["id": AppConstants.fieldGroupName, "value": groupName])
        }

        let body: [String: Any] = [
            "request": [
                "requester": [
                    "name": profile.username.isEmpty ? profile.name : profile.username,
                    "email": profile.contactEmail,
                ],
                "subject": AppConstants.subject,
                "comment": ["body": profile.description],
                "custom_fields": customFields,
            ]
        ]

        let url = baseURL.appendingPathComponent("api/v2/requests")
        var request = makeRequest(url: url, method: "POST")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.setValue(token, forHTTPHeaderField: "X-CSRF-Token")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw ZendeskError.network("no response") }
        guard (200..<300).contains(http.statusCode) else {
            throw ZendeskError.http(http.statusCode, decodeErrorMessage(data))
        }
        return try JSONDecoder().decode(TicketResponse.self, from: data).request
    }

    private struct TicketResponse: Codable {
        let request: TicketResult
    }

    // MARK: - Utilitaires

    private func makeRequest(url: URL, method: String) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method
        if method == "POST" {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        return request
    }

    private func decodeErrorMessage(_ data: Data) -> String {
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let error = json["error"] as? String {
            return error
        }
        return String(data: data, encoding: .utf8) ?? ""
    }
}
