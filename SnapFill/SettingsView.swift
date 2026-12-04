import SwiftUI

/// Réglages : gestion des profils + section « À propos » + boutons de soutien (Ko-fi / GitHub).
struct SettingsView: View {
    @StateObject private var profiles = ProfileManager.shared
    @StateObject private var themeManager = ThemeManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var showEditor = false
    @State private var editingProfile: Profile?

    var body: some View {
        NavigationStack {
            List {
                // MARK: Apparence
                Section(String(localized: "settings.theme")) {
                    Picker(String(localized: "settings.theme"), selection: $themeManager.theme) {
                        Text(String(localized: "settings.theme.light")).tag(AppTheme.light)
                        Text(String(localized: "settings.theme.dark")).tag(AppTheme.dark)
                        Text(String(localized: "settings.theme.system")).tag(AppTheme.system)
                    }
                    Text(String(localized: "settings.theme.hint"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // MARK: Profils
                Section(String(localized: "settings.profiles")) {
                    ForEach(profiles.profiles) { p in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(p.name.isEmpty ? String(localized: "profile.none") : p.name)
                                    .font(.body)
                                if p.id == profiles.activeProfileID {
                                    Text(String(localized: "settings.activeProfile"))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Button {
                                profiles.setActive(p.id)
                            } label: {
                                Image(systemName: p.id == profiles.activeProfileID ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(p.id == profiles.activeProfileID ? .green : .secondary)
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                pendingDelete = p.id
                            } label: {
                                Label(String(localized: "button.delete"), systemImage: "trash")
                            }
                        }
                        .onTapGesture {
                            profiles.setActive(p.id)
                        }
                    }

                    if profiles.profiles.isEmpty {
                        Text(String(localized: "settings.empty"))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Text(String(localized: "settings.profiles.hint"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // MARK: À propos
                Section(String(localized: "settings.about")) {
                    Text(String(localized: "about.description"))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(String(localized: "settings.title"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        editingProfile = Profile()
                        showEditor = true
                    } label: {
                        Image(systemName: "plus")
                            .accessibilityLabel(String(localized: "button.addProfile"))
                    }
                }
            }
            .sheet(isPresented: $showEditor) {
                ProfileEditorView(profile: editingProfile ?? Profile())
            }
            .alert(String(localized: "alert.delete.title"), isPresented: .constant(pendingDelete != nil)) {
                Button(String(localized: "button.delete"), role: .destructive) {
                    if let id = pendingDelete { profiles.delete(id: id) }
                    pendingDelete = nil
                }
                Button(String(localized: "button.cancel"), role: .cancel) { pendingDelete = nil }
            } message: {
                Text(String(localized: "alert.delete.message"))
            }
            // Boutons de soutien collés en bas des Réglages (style calcul'ette)
            .safeAreaInset(edge: .bottom) {
                SupportFooterView()
                    .padding(.horizontal)
                    .padding(.vertical, 20)
                    .background(Color(.systemGroupedBackground).ignoresSafeArea(edges: .bottom))
            }
        }
    }

    @State private var pendingDelete: UUID?
}

// MARK: - Boutons de soutien (Ko-fi + GitHub)

/// Reproduit nativement le widget de soutien de calcul'ette :
/// bouton Ko-fi (bleu #72A4F2, tasse + cœur) et bouton GitHub (sombre),
/// avec en-tête et remerciement.
struct SupportFooterView: View {
    private func open(_ url: URL) {
        UIApplication.shared.open(url)
    }

    var body: some View {
        VStack(spacing: 10) {
            Text(String(localized: "support.header"))
                .font(.footnote)
                .foregroundStyle(.secondary)

            // Bouton Ko-fi : rempli, bleu Ko-fi, texte blanc, tasse + cœur
            Button {
                open(AppConstants.koFiURL)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "cup.and.saucer.fill")
                    Text(String(localized: "button.kofi"))
                        .font(.headline)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(AppConstants.kofiBlue, in: Capsule())
                .shadow(color: AppConstants.kofiBlue.opacity(0.35), radius: 8, y: 3)
            }
            .buttonStyle(.plain)

            // Bouton GitHub : rempli sombre, texte blanc, marque GitHub + handle
            Button {
                open(AppConstants.githubURL)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "mark.github")
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "button.github"))
                            .font(.headline)
                        Text(String(localized: "github.handle"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color(.label), in: Capsule())
            }
            .buttonStyle(.plain)

            Text(String(localized: "support.thanks"))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Éditeur de profil

struct ProfileEditorView: View {
    @StateObject private var profiles = ProfileManager.shared
    @Environment(\.dismiss) private var dismiss

    private let profile: Profile

    @State private var name: String
    @State private var contactEmail: String
    @State private var username: String
    @State private var accountEmail: String
    @State private var mobile: String
    @State private var description: String

    init(profile: Profile) {
        self.profile = profile
        _name = State(initialValue: profile.name)
        _contactEmail = State(initialValue: profile.contactEmail)
        _username = State(initialValue: profile.username)
        _accountEmail = State(initialValue: profile.accountEmail)
        _mobile = State(initialValue: profile.mobile)
        _description = State(initialValue: profile.description)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(String(localized: "field.profileName")) {
                    TextField(String(localized: "field.profileName"), text: $name)
                }
                Section(String(localized: "section.prefilled")) {
                    TextField(String(localized: "field.contactEmail"), text: $contactEmail)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                    TextField(String(localized: "field.username"), text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField(String(localized: "field.accountEmail"), text: $accountEmail)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                    TextField(String(localized: "field.mobile"), text: $mobile)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.phonePad)
                }
                Section(String(localized: "field.description")) {
                    TextEditor(text: $description)
                        .frame(minHeight: 120)
                        .scrollContentBackground(.hidden)
                }
                Section {
                    Button(String(localized: "button.save")) { save() }
                }
            }
            .navigationTitle(String(localized: "settings.profiles"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(String(localized: "button.cancel")) { dismiss() }
                }
            }
        }
    }

    private func save() {
        if profiles.profiles.firstIndex(where: { $0.id == profile.id }) == nil {
            // Nouveau profil
            profiles.add(Profile(
                name: name,
                contactEmail: contactEmail,
                username: username,
                accountEmail: accountEmail,
                mobile: mobile,
                description: description
            ))
        } else {
            profiles.update(Profile(
                id: profile.id,
                name: name,
                contactEmail: contactEmail,
                username: username,
                accountEmail: accountEmail,
                mobile: mobile,
                description: description
            ))
        }
        dismiss()
    }
}
