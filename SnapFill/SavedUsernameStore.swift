import Foundation
import SwiftUI

/// Stocke en mémoire persistante la liste des pseudos d'amis enregistrés,
/// pour pré-remplir le champ « Nom d'utilisateur de l'ami ».
final class SavedUsernameStore: ObservableObject {
    static let shared = SavedUsernameStore()

    @Published var usernames: [String] {
        didSet {
            UserDefaults.standard.set(usernames, forKey: Self.storageKey)
        }
    }

    private static let storageKey = "snapfill.savedUsernames"

    init() {
        usernames = UserDefaults.standard.stringArray(forKey: Self.storageKey) ?? []
    }

    func save(_ username: String) {
        let trimmed = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !usernames.contains(trimmed) else { return }
        usernames.append(trimmed)
    }

    func remove(_ username: String) {
        usernames.removeAll { $0 == username }
    }
}
