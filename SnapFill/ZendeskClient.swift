import Foundation

/// Client minimal Zendesk (API v2) pour SnapFill.
///
/// Formulaire : Snapchat Streak Restoration (form_id 149423)
/// https://help.snapchat.com/hc/fr/requests/new
final class ZendeskClient: ObservableObject {
    static let shared = ZendeskClient()

    private let baseURL = AppConstants.zendeskBaseURL
    private let timeout: TimeInterval = 30

    private var csrfToken: String?
    private let tokenLock = NSLock()

    enum ZendeskError: LocalizedError, Identifiable {
        case invalidEmail(String)
        case invalidData(String)
        case auth(String)
        case http(code: Int, description: String, details: String)
        case network(String)
        case decoding(String)

        var id: String { String(describing: self) }

        var errorDescription: String? {
            switch self {
            case .invalidEmail(let detail):
                return detail
            case .invalidData(let detail):
                return detail
            case .auth(let detail):
                return detail
            case .http(_, _, let details):
                return details
            case .network(let detail):
                return detail
            case .decoding(let detail):
                return detail
            }
        }
    }

    /// Valide la syntaxe d'une adresse e-mail (RFC 5322 simplifié).
    static func isValidEmail(_ email: String) -> Bool {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        let pattern = "^[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,}$"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
            return false
        }
        let range = NSRange(location: 0, length: trimmed.utf16.count)
        return regex.firstMatch(in: trimmed, options: [], range: range) != nil
    }

    /// Récupère l'authenticité/CSRF (requis pour toute requête en écriture).
    /// La réponse contient le token sous user.authenticity_token (et un cookie _zendesk_csrf_token).
    private func fetchCSRFToken() async throws -> String {
        tokenLock.lock()
        if let token = csrfToken {
            tokenLock.unlock()
            return token
        }
        tokenLock.unlock()

        guard let url = URL(string: "\(baseURL)/api/v2/users/me.json") else {
            throw ZendeskError.invalidData("URL invalide.")
        }
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.timeoutInterval = timeout
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw ZendeskError.network("Réponse invalide de l'API.")
        }
        guard (200..<300).contains(http.statusCode) else {
            throw ZendeskError.http(code: http.statusCode, description: "Échec de l'identification.", details: "Échec de l'identification (HTTP \(http.statusCode)).")
        }
        let wrapper = try JSONDecoder().decode(CSRFResponse.self, from: data)
        tokenLock.lock()
        csrfToken = wrapper.user.authenticityToken
        tokenLock.unlock()
        return wrapper.user.authenticityToken
    }

    /// Validation côté client (le Zendesk renvoie 422 RecordInvalid si ces champs sont invalides).
    /// Utilisée avant d'ouvrir le formulaire dans le navigateur : on vérifie que tout
    /// est cohérent pour que l'utilisateur ne se retrouve pas avec un formulaire invalide.
    static func validate(
        profile: Profile,
        chatType: ChatType,
        friendUsername: String,
        groupName: String
    ) throws {
        let contactEmail = profile.contactEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let accountEmail = profile.accountEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let friend = friendUsername.trimmingCharacters(in: .whitespacesAndNewlines)
        let group = groupName.trimmingCharacters(in: .whitespacesAndNewlines)

        if contactEmail.isEmpty {
            throw ZendeskError.invalidEmail("Le champ « Votre e-mail » est vide : remplissez l'adresse e-mail de contact.")
        }
        if !Self.isValidEmail(contactEmail) {
            throw ZendeskError.invalidEmail("Le champ « Votre e-mail » n'est pas une adresse valide : « \(contactEmail) » est mal formaté.")
        }
        if !accountEmail.isEmpty && !Self.isValidEmail(accountEmail) {
            throw ZendeskError.invalidEmail("L'e-mail associé au compte n'est pas une adresse valide : « \(accountEmail) » est mal formaté.")
        }
        if profile.mobile.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw ZendeskError.invalidData("Le champ « Numéro mobile » est obligatoire (avec indicatif, ex. +33 6 12 34 56 78) : le formulaire Snapchat le requiert.")
        }
        if friend.isEmpty && chatType == .individual {
            throw ZendeskError.invalidData("Remplissez le champ « Nom d'utilisateur de l'ami ».")
        }
        if group.isEmpty && chatType == .group {
            throw ZendeskError.invalidData("Remplissez le champ « Nom du groupe ».")
        }
    }

    /// Envoie la demande Zendesk (formulaire Snapchat Streak Restoration).
    /// - Parameters:
    ///   - profile: le profil pré-rempli
    ///   - chatType: `individual` ou `group`
    ///   - friendUsername: nom d'utilisateur du/des ami(s) (obligatoire)
    ///   - groupName: nom du groupe (obligatoire en mode groupe)
    ///   - recaptchaToken: token reCAPTCHA valide (généré par un navigateur/WebView).
    ///     Snapchat ne traite le ticket de restauration que si ce token est valide.
    func submit(
        profile: Profile,
        chatType: ChatType,
        friendUsername: String,
        groupName: String,
        recaptchaToken: String
    ) async throws -> TicketResult {
        // ---- Validation côté client ----
        try Self.validate(profile: profile, chatType: chatType, friendUsername: friendUsername, groupName: groupName)

        // Variables utilisees ci-dessous (re-declarees apres la validation).
        let contactEmail = profile.contactEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let accountEmail = profile.accountEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let friend = friendUsername.trimmingCharacters(in: .whitespacesAndNewlines)
        let group = groupName.trimmingCharacters(in: .whitespacesAndNewlines)

        let csrf = try await fetchCSRFToken()
        guard let url = URL(string: "\(baseURL)/api/v2/requests") else {
            throw ZendeskError.invalidData("URL invalide.")
        }

        // Identifiants des champs du formulaire (cf. AppConstants).
        var customFields: [[String: Any]] = []
        appendField(&customFields, AppConstants.fieldUsername, profile.username)
        appendField(&customFields, AppConstants.fieldAccountEmail, accountEmail)
        appendField(&customFields, AppConstants.fieldMobile, profile.mobile)
        appendField(&customFields, AppConstants.fieldChatType, chatType.chatTypeTag)
        appendField(&customFields, AppConstants.fieldFriendUsername, friend)
        appendField(&customFields, AppConstants.fieldGroupName, group)
        appendField(&customFields, AppConstants.fieldDescription, profile.description)

        // Sujet exact du formulaire « Snapstreaks Restore » (pré-sélectionné par le
        // formulaire web). Snapchat routera le ticket selon ce sujet : un sujet
        // différent fait créer le ticket sans qu'il soit traité (streak non restauré).
        let subject = AppConstants.subject
        let description = profile.description.trimmingCharacters(in: .whitespacesAndNewlines)
        let comment = description
            .isEmpty
            ? "Bonjour, je souhaite restaurer mon streak Snapchat :\n\n\(friend.isEmpty ? group : friend)\n\(chatType == .individual ? "Chat avec un ami" : "Groupe")"
            : description

        var body = Dictionary<String, Any>()
        body["subject"] = subject
        body["comment"] = ["body": comment]
        if !contactEmail.isEmpty {
            let displayName = profile.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? contactEmail : profile.name
            body["requester"] = ["name": displayName, "email": contactEmail]
        }
        if !customFields.isEmpty {
            body["custom_fields"] = customFields
        }

        // `ticket_form_id` DOIT être à l'intérieur de `request` (comme le formulaire web
        // soumet request[ticket_form_id]). S'il est à la racine du payload, Zendesk ne
        // active pas le formulaire et ignore les champs conditionnels (Chat Type,
        // pseudo de l'ami, description) : le ticket est créé mais Snapchat ne peut pas
        // le traiter → la flamme n'est pas restaurée.
        body["ticket_form_id"] = AppConstants.ticketFormID
        // Le formulaire web soumet un champ « g-recaptcha-response » (token reCAPTCHA).
        // Sa PRÉSENCE dans le payload active le traitement du formulaire par Zendesk :
        // sans lui, le ticket est créé mais les champs conditionnels (chat type,
        // pseudo de l'ami, mobile…) ne sont pas sauvegardés et Snapchat ne traite
        // pas la demande → la flamme n'est pas restaurée. On l'envoie (vide si on
        // n'a pas de token valide) pour que le formulaire soit pris en compte.
        var payload: [String: Any] = ["request": body]
        payload["g-recaptcha-response"] = recaptchaToken
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = timeout
        req.setValue("application/json;charset=utf-8", forHTTPHeaderField: "Content-Type")
        req.setValue(csrf, forHTTPHeaderField: "X-CSRF-Token")
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw ZendeskError.network("Réponse invalide de l'API.")
        }

        let pretty = (String(data: data, encoding: .utf8) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        if (200..<300).contains(http.statusCode) {
            // Réponse Zendesk : {"request":{"id":123,"url":"...","status":"new"}}
            if let wrapper = try? JSONDecoder().decode(TicketResponse.self, from: data) {
                return wrapper.request
            }
            // Fallback : structure plate (id au niveau racine)
            if let ticket = try? JSONDecoder().decode(TicketResult.self, from: data) {
                return ticket
            }
            return TicketResult(id: 0, url: nil, status: nil)
        }

        // Erreur : extraire les détails de validation (422 RecordInvalid) si disponibles.
        // Structure Zendesk : {"error":"RecordInvalid","description":"...","details":{"base":[{"description":"..."}],"requester":[{"description":"..."}]}}
        var validationDetails: [String] = []
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let details = json["details"] as? [String: Any] {
                for (_, value) in details {
                    collectDescriptions(value, into: &validationDetails)
                }
            }
        }
        if !validationDetails.isEmpty {
            let message = validationDetails
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .joined(separator: "\n")
            throw ZendeskError.http(code: http.statusCode, description: message, details: message)
        }

        if http.statusCode == 422 {
            throw ZendeskError.http(code: 422, description: "Erreur de validation des champs.", details: "Erreur de validation des champs (HTTP 422). Vérifiez les informations saisies.")
        }
        throw ZendeskError.http(code: http.statusCode, description: pretty, details: "La demande n'a pas pu être envoyée (HTTP \(http.statusCode)). Réessayez plus tard.")
    }

    /// Collecte les « description » d'erreur de validation depuis l'arbre JSON de l'API.
    private func collectDescriptions(_ node: Any, into out: inout [String]) {
        if let dict = node as? [String: Any] {
            if let desc = dict["description"] as? String {
                out.append(desc)
            }
            for value in dict.values {
                collectDescriptions(value, into: &out)
            }
        } else if let array = node as? [Any] {
            for item in array {
                collectDescriptions(item, into: &out)
            }
        }
    }

    private func appendField(_ fields: inout [[String: Any]], _ id: Int, _ value: String) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        fields.append(["id": id, "value": trimmed])
    }
}

private struct CSRFResponse: Decodable {
    let user: CSRFUser
}
private struct CSRFUser: Decodable {
    let authenticityToken: String
    enum CodingKeys: String, CodingKey { case authenticityToken = "authenticity_token" }
}

/// Enveloppe de la réponse Zendesk : {"request": {...}}
private struct TicketResponse: Decodable {
    let request: TicketResult
}
