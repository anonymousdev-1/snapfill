import Foundation
import SwiftUI

/// Gère la liste des profils et le profil actif.
/// Les profils sont stockés en JSON dans le Documents de l'app (local, hors iCloud).
@MainActor
final class ProfileManager: ObservableObject {
    static let shared = ProfileManager()

    @Published private(set) var profiles: [Profile] = []
    @Published var activeProfileID: UUID?

    private let storageKey = "snapfill.profiles.v1"
    private let activeKey = "snapfill.activeProfile.v1"

    private init() {
        load()
    }

    // MARK: - Chargement / sauvegarde

    func load() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([Profile].self, from: data),
           !decoded.isEmpty {
            profiles = decoded
        } else {
            profiles = [Profile(name: "Profil 1")]
        }

        if let savedID = UserDefaults.standard.data(forKey: activeKey),
           let id = try? JSONDecoder().decode(UUID.self, from: savedID),
           profiles.contains(where: { $0.id == id }) {
            activeProfileID = id
        } else {
            activeProfileID = profiles.first?.id
        }
    }

    func persist() {
        if let data = try? JSONEncoder().encode(profiles) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
        if let id = activeProfileID, let data = try? JSONEncoder().encode(id) {
            UserDefaults.standard.set(data, forKey: activeKey)
        }
    }

    // MARK: - Actions

    var activeProfile: Profile? {
        profiles.first { $0.id == activeProfileID }
    }

    func setActive(_ id: UUID) {
        activeProfileID = id
        persist()
    }

    func add(_ profile: Profile) {
        profiles.append(profile)
        activeProfileID = profile.id
        persist()
    }

    func update(_ profile: Profile) {
        guard let index = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        profiles[index] = profile
        persist()
    }

    func delete(id: UUID) {
        let wasActive = (activeProfileID == id)
        profiles.removeAll { $0.id == id }
        if wasActive {
            activeProfileID = profiles.first?.id
        }
        persist()
    }
}
