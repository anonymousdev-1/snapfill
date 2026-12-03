import Foundation

/// Un profil contient toutes les valeurs pré-remplies du formulaire.
struct Profile: Identifiable, Codable {
    var id: UUID
    var name: String
    var contactEmail: String
    var username: String
    var accountEmail: String
    var mobile: String
    var description: String

    init(
        id: UUID = UUID(),
        name: String = "",
        contactEmail: String = "",
        username: String = "",
        accountEmail: String = "",
        mobile: String = "",
        description: String = ""
    ) {
        self.id = id
        self.name = name
        self.contactEmail = contactEmail
        self.username = username
        self.accountEmail = accountEmail
        self.mobile = mobile
        self.description = description
    }
}

/// Type de conversation, correspond au menu déroulant du formulaire.
enum ChatType: String, CaseIterable, Codable {
    case individual
    case group

    var chatTypeTag: String {
        switch self {
        case .individual: return AppConstants.chatTypeIndividual
        case .group: return AppConstants.chatTypeGroup
        }
    }
}

/// Résultat renvoyé par l'API Zendesk après une soumission.
struct TicketResult: Codable {
    let id: Int
    let url: String?
    let status: String?
}
