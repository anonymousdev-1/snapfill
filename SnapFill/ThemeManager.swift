import SwiftUI

/// Gestion du thème : clair / sombre / système, persistant via UserDefaults.
/// Appliqué à l'application via `.preferredColorScheme` dans SnapFillApp.
enum AppTheme: String, CaseIterable, Codable {
    case light
    case dark
    case system

    /// La couleur de style désirée pour la vue, ou nil pour « système ».
    var colorScheme: ColorScheme? {
        switch self {
        case .light: return .light
        case .dark: return .dark
        case .system: return nil
        }
    }
}

final class ThemeManager: ObservableObject {
    static let shared = ThemeManager()

    @Published var theme: AppTheme {
        didSet {
            UserDefaults.standard.set(theme.rawValue, forKey: Self.storageKey)
        }
    }

    private static let storageKey = "snapfill.theme"

    init() {
        let saved = UserDefaults.standard.string(forKey: Self.storageKey)
        theme = (saved.flatMap { AppTheme(rawValue: $0) }) ?? .system
    }
}
