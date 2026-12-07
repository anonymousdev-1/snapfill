import Foundation
import SwiftUI

/// Configuration fixede de l'app : point d'accès Zendesk et IDs des champs
/// du formulaire « Snapstreaks Restore » (ticket_form_id = 149423).
struct AppConstants {
    /// Base de l'API Zendesk hébergée par Snapchat (Help Center).
    static let zendeskBaseURL = "https://help.snapchat.com"

    /// ID du formulaire « Snapstreaks Restore » (cf.
    /// https://help.snapchat.com/hc/requests/new?ticket_form_id=149423)
    static let ticketFormID = 149423

    // MARK: - IDs des champs du formulaire (récupérés via l'API Zendesk)

    /// Username
    static let fieldUsername = 24281229
    /// E-mail associé au compte Snapchat
    static let fieldAccountEmail = 24335325
    /// Numéro mobile (avec indicatif)
    static let fieldMobile = 24369716
    /// Type de conversation (champ tagger)
    static let fieldChatType = 20471844629908
    /// Nom d'utilisateur de l'ami (affiché si « un ami »)
    static let fieldFriendUsername = 24369736
    /// Nom du groupe (affiché si « groupe »)
    static let fieldGroupName = 36936522119316
    /// Description / message du ticket
    static let fieldDescription = 22808619

    // MARK: - Valeurs du menu déroulant « Chat Type »

    static let chatTypeIndividual = "snapstreak_restoration_individual"
    static let chatTypeGroup = "snapstreak_restoration_group"

    /// Objet du ticket (pré-sélectionné par le formulaire)
    static let subject = "Snapstreaks Restore"

    /// Sitekey reCAPTCHA v3 du formulaire Snapchat (prélevé sur le formulaire web).
    /// Le token valide généré avec cette clé est ce qui fait que Snapchat traite
    /// le ticket de restauration de la flamme.
    static let recaptchaSiteKey = "6Lc6H1UrAAAAAOk1jhtl8xM3ppYNtG5e27BK8RNU"

    /// URL du formulaire web « Snapstreaks Restore ».
    /// C'est le formulaire qui RESTORE LA FLAMBEE : il est protégé par reCAPTCHA
    /// (token valide généré par le navigateur). Une app native (sans WebView) ne
    /// peut pas générer ce token, donc la soumission se fait dans le navigateur
    /// système (SFSafariViewController) pour que Snapchat traite la demande.
    /// Le chemin correct est « fr-fr » (et non « fr ») avec « co=true ».
    static let formURL = URL(string: "https://help.snapchat.com/hc/fr-fr/requests/new?co=true&ticket_form_id=149423")!

    // MARK: - Liens (Ko-fi & GitHub)

    static let koFiURL = URL(string: "https://ko-fi.com/T6S12AUCBR")!
    static let githubURL = URL(string: "https://github.com/anonymousdev-1")!

    /// Couleur officielle du widget Ko-fi (#72A4F2).
    static let kofiBlue = Color(red: 0x72 / 255.0, green: 0xA4 / 255.0, blue: 0xF2 / 255.0)
}
