import SwiftUI

/// Écran principal : le formulaire Snapchat pré-rempli.
/// Seuls « type de conversation » et « nom de l'ami / du groupe » restent libres.
struct ContentView: View {
    @StateObject private var profiles = ProfileManager.shared

    @State private var description: String = ""
    @State private var chatType: ChatType = .individual
    @State private var friendUsername: String = ""
    @State private var groupName: String = ""

    @State private var isSubmitting = false
    @State private var ticketID: Int?
    @State private var errorMessage: String?
    @State private var showConfirm = false
    @State private var showSettings = false

    private var profile: Profile? { profiles.activeProfile }

    var body: some View {
        NavigationStack {
            Form {
                // MARK: Sélection du profil actif
                Section {
                    Picker(String(localized: "settings.activeProfile"), selection: $profiles.activeProfileID) {
                        ForEach(profiles.profiles) { p in
                            Text(p.name.isEmpty ? String(localized: "profile.none") : p.name)
                                .tag(p.id)
                        }
                    }
                }

                // MARK: Informations pré-remplies (lecture seule)
                Section(String(localized: "section.prefilled")) {
                    if let p = profile {
                        readOnlyField(String(localized: "field.contactEmail"), value: p.contactEmail)
                        readOnlyField(String(localized: "field.username"), value: p.username)
                        readOnlyField(String(localized: "field.accountEmail"), value: p.accountEmail)
                        readOnlyField(String(localized: "field.mobile"), value: p.mobile)
                    } else {
                        Text(String(localized: "settings.empty"))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }

                // MARK: Description (pré-remplie, modifiable)
                Section(String(localized: "field.description")) {
                    TextEditor(text: $description)
                        .frame(minHeight: 100)
                        .scrollContentBackground(.hidden)
                }

                // MARK: Votre demande (2 champs libres)
                Section(String(localized: "section.request")) {
                    Picker(String(localized: "field.chatType"), selection: $chatType) {
                        Text(String(localized: "chatType.individual")).tag(ChatType.individual)
                        Text(String(localized: "chatType.group")).tag(ChatType.group)
                    }
                    .pickerStyle(.menu)

                    if chatType == .individual {
                        TextField(String(localized: "field.friendUsername"), text: $friendUsername)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } else {
                        TextField(String(localized: "field.groupName"), text: $groupName)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }

                    Text(String(localized: "hint.manualFields"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // MARK: Soumission
                Section {
                    Button(action: { showConfirm = true }) {
                        if isSubmitting {
                            HStack {
                                ProgressView().tint(.white)
                                Text(String(localized: "state.loading"))
                            }
                        } else {
                            Text(String(localized: "button.submit"))
                        }
                    }
                    .disabled(isSubmitting || profile == nil)
                }
            }
            .navigationTitle(String(localized: "app.title"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .alert(String(localized: "alert.confirm.title"), isPresented: $showConfirm) {
                Button(String(localized: "button.submit"), role: .destructive) { performSubmit() }
                Button(String(localized: "button.cancel"), role: .cancel) {}
            } message: {
                Text(String(localized: "alert.confirm.message"))
            }
            .alert(String(localized: "state.success.title"), isPresented: .constant(ticketID != nil)) {
                Button(String(localized: "button.settings"), role: .cancel) { ticketID = nil }
            } message: {
                if let id = ticketID {
                    Text(String(format: String(localized: "state.success.message"), String(id)))
                } else {
                    EmptyView()
                }
            }
            .alert(String(localized: "state.error.title"), isPresented: .constant(errorMessage != nil)) {
                Button(String(localized: "button.cancel"), role: .cancel) { errorMessage = nil }
            } message: {
                if let message = errorMessage {
                    Text(message)
                } else {
                    EmptyView()
                }
            }
            .onChange(of: profiles.activeProfileID) { _, newID in
                syncFromProfile(newID)
            }
            .onAppear { syncFromProfile(profiles.activeProfileID) }
        }
    }

    // MARK: - Pré-remplissage

    private func syncFromProfile(_ id: UUID?) {
        guard let p = profiles.profiles.first(where: { $0.id == id }) else { return }
        description = p.description
        friendUsername = ""
        groupName = ""
    }

    private func readOnlyField(_ label: String, value: String) -> some View {
        TextField(label, text: .constant(value))
            .disabled(true)
    }

    // MARK: - Soumission

    private func performSubmit() {
        guard let p = profile else { return }
        let missing = chatType == .individual ? friendUsername.isEmpty : groupName.isEmpty
        if missing {
            errorMessage = String(localized: "state.error.invalid")
            return
        }
        isSubmitting = true
        Task {
            do {
                let result = try await ZendeskClient.shared.submit(
                    profile: p,
                    chatType: chatType,
                    friendUsername: friendUsername,
                    groupName: groupName
                )
                ticketID = result.id
            } catch {
                errorMessage = error.localizedDescription
            }
            isSubmitting = false
        }
    }
}
