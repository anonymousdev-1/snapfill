import SwiftUI

@main
struct SnapFillApp: App {
    @StateObject private var profileManager = ProfileManager.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(profileManager)
        }
    }
}
