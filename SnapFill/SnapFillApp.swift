import SwiftUI

@main
struct SnapFillApp: App {
    @StateObject private var profileManager = ProfileManager.shared
    @StateObject private var themeManager = ThemeManager.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(profileManager)
                .environmentObject(themeManager)
                // Applique le thème choisi (clair / sombre / système) à toute l'application.
                .preferredColorScheme(themeManager.theme.colorScheme)
        }
    }
}
