import SwiftUI
import WebKit

/// Écran principal : le formulaire Snapchat pré-rempli.
/// Seuls « type de conversation » et « nom de l'ami / du groupe » restent libres.
struct ContentView: View {
    @StateObject private var profiles = ProfileManager.shared
    @StateObject private var savedUsernames = SavedUsernameStore.shared
    @StateObject private var recaptcha = RecaptchaTokenProvider()

    @State private var description: String = ""
    @State private var chatType: ChatType = .individual
    @State private var friendUsername: String = ""
    @State private var groupName: String = ""
    @State private var wantsToSaveFriend: Bool = false

    @State private var isSubmitting = false
    @State private var ticketID: Int?
    @State private var errorMessage: String?
    @State private var showRecaptchaWebView = false
    @State private var showConfirm = false
    @State private var showSettings = false
    @State private var showSavedFriends = false

    private var profile: Profile? { profiles.activeProfile }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // MARK: En-tête
                    headerView

                    if let p = profile {
                        prefilledCard(p)
                        descriptionCard
                        manuallyEditableCard
                    } else {
                        emptyProfileCard
                    }

                    submitCard
                }
                .padding(.horizontal)
                .padding(.vertical, 12)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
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
            .sheet(isPresented: $showSavedFriends) {
                SavedFriendsView { name in
                    friendUsername = name
                }
            }
            .alert(String(localized: "alert.confirm.title"), isPresented: $showConfirm) {
                Button(String(localized: "button.submit"), role: .destructive) { performSubmit() }
                Button(String(localized: "button.cancel"), role: .cancel) {}
            } message: {
                Text(String(localized: "alert.confirm.message"))
            }
            .sheet(isPresented: $showRecaptchaWebView) {
                RecaptchaWebView(provider: recaptcha)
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

    // MARK: - En-tête

    private var headerView: some View {
        VStack(spacing: 6) {
            Image(systemName: "sparkles.rectangle.stack.fill")
                .font(.system(size: 38, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background(LinearGradient(colors: [AppConstants.kofiBlue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: AppConstants.kofiBlue.opacity(0.4), radius: 12, y: 6)

            Text(String(localized: "app.title"))
                .font(.title2.weight(.bold))
                .foregroundStyle(.primary)
            Text(String(localized: "section.prefilled"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Carte informations pré-remplies

    private func prefilledCard(_ p: Profile) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            cardHeader(String(localized: "section.prefilled"), icon: "info.circle")

            if p.contactEmail.isEmpty && p.username.isEmpty && p.accountEmail.isEmpty && p.mobile.isEmpty {
                Text(String(localized: "settings.empty"))
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                prefilledRow(String(localized: "field.contactEmail"), value: p.contactEmail, icon: "envelope")
                prefilledRow(String(localized: "field.username"), value: p.username, icon: "person")
                prefilledRow(String(localized: "field.accountEmail"), value: p.accountEmail, icon: "at")
                prefilledRow(String(localized: "field.mobile"), value: p.mobile, icon: "phone")
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func prefilledRow(_ label: String, value: String, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(AppConstants.kofiBlue)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value.isEmpty ? "—" : value)
                    .font(.body)
                    .fontWeight(.medium)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Carte demande (champs libres)

    private var manuallyEditableCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            cardHeader(String(localized: "section.request"), icon: "message")

            Picker(String(localized: "field.chatType"), selection: $chatType) {
                Text(String(localized: "chatType.individual")).tag(ChatType.individual)
                Text(String(localized: "chatType.group")).tag(ChatType.group)
            }
            .pickerStyle(.menu)

            if chatType == .individual {
                friendField
            } else {
                TextField(String(localized: "field.groupName"), text: $groupName)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
            }

            Text(String(localized: "hint.manualFields"))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    @ViewBuilder
    private var friendField: some View {
        VStack(spacing: 10) {
            TextField(String(localized: "field.friendUsername"), text: $friendUsername)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)

            // Option « Enregistrer le pseudo de l'ami »
            Toggle(isOn: $wantsToSaveFriend) {
                Label(String(localized: "option.saveFriend"), systemImage: "bookmark")
                    .font(.callout)
            }
            .tint(AppConstants.kofiBlue)

            // Pill de navigation vers les pseudos enregistrés
            Button {
                showSavedFriends = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "bookmark.fill")
                    Text(String(localized: "option.savedFriends"))
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppConstants.kofiBlue)
                .padding(.vertical, 6)
                .padding(.horizontal, 12)
                .background(AppConstants.kofiBlue.opacity(0.12), in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Carte description

    private var descriptionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            cardHeader(String(localized: "field.description"), icon: "text.alignleft")
            TextEditor(text: $description)
                .frame(minHeight: 90)
                .scrollContentBackground(.hidden)
                .font(.body)
                .padding(4)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Carte soumission

    private var submitCard: some View {
        VStack(spacing: 12) {
            Button(action: { showConfirm = true }) {
                if isSubmitting {
                    HStack(spacing: 8) {
                        ProgressView().tint(.white)
                        Text(String(localized: "state.loading"))
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    Label(String(localized: "button.submit"), systemImage: "paperplane.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(LinearGradient(colors: [AppConstants.kofiBlue, .purple], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
            .disabled(isSubmitting || profile == nil)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - État sans profil

    private var emptyProfileCard: some View {
        VStack(spacing: 8) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text(String(localized: "settings.empty"))
                .font(.callout)
                .foregroundStyle(.secondary)
            Button(String(localized: "button.settings")) { showSettings = true }
                .buttonStyle(.bordered)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Réutilisables

    private func cardHeader(_ title: String, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(AppConstants.kofiBlue)
            Text(title)
                .font(.headline)
                .fontWeight(.semibold)
        }
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Pré-remplissage

    private func syncFromProfile(_ id: UUID?) {
        guard let p = profiles.profiles.first(where: { $0.id == id }) else { return }
        description = p.description
        friendUsername = ""
        groupName = ""
        wantsToSaveFriend = false
    }

    // MARK: - Soumission

    private func performSubmit() {
        guard let p = profile else { return }
        isSubmitting = true
        Task {
            do {
                // Utilise la description modifiee dans l'ecran (sinon la version fige du profil).
                var submitted = p
                submitted.description = description

                // Validation cote client : on verifie que tout est coherent avant
                // de soumettre.
                try ZendeskClient.validate(
                    profile: submitted,
                    chatType: chatType,
                    friendUsername: friendUsername,
                    groupName: groupName
                )

                // Genere un token reCAPTCHA valide en chargeant la VRAIE page
                // Snapchat dans un WebView visible (reCAPTCHA n'initialise pas
                // sur une origine about:blank). Le WebView ne sert qu'a cela.
                DispatchQueue.main.async {
                    showRecaptchaWebView = true
                }
                let recaptchaToken = await withCheckedContinuation { continuation in
                    recaptcha.fetchToken { token in
                        continuation.resume(returning: token)
                    }
                }
                DispatchQueue.main.async {
                    showRecaptchaWebView = false
                }
                guard let token = recaptchaToken, !token.isEmpty, !token.hasPrefix("__ERROR__") else {
                    throw ZendeskClient.ZendeskError.invalidData(
                        "Le token de securite (reCAPTCHA) n'a pas pu etre obtenu. " +
                        "Verifiez votre connexion et reessayez."
                    )
                }

                // Soumet la demande via l'API Zendesk avec TOUTS les champs pre-remplis
                // ET le token reCAPTCHA valide : Snapchat traite alors le ticket et
                // restaure la flamme (sans saisie manuelle).
                let result = try await ZendeskClient.shared.submit(
                    profile: submitted,
                    chatType: chatType,
                    friendUsername: friendUsername,
                    groupName: groupName,
                    recaptchaToken: token
                )

                DispatchQueue.main.async {
                    ticketID = result.id
                }

                // Option enregistrer le pseudo de l'ami
                if wantsToSaveFriend && chatType == .individual {
                    savedUsernames.save(friendUsername)
                }
            } catch {
                DispatchQueue.main.async {
                    errorMessage = error.localizedDescription
                }
            }
            DispatchQueue.main.async {
                isSubmitting = false
            }
        }
    }
}

// MARK: - Liste des pseudos enregistrés

/// Écran des pseudos d'amis enregistrés (sélectionnable + suppression).
/// Sélectionne un pseudo pour le pré-remplir dans le champ de l'ami.
struct SavedFriendsView: View {
    @StateObject private var savedUsernames = SavedUsernameStore.shared
    @Environment(\.dismiss) private var dismiss
    /// Callback déclenché lors d'une sélection (pré-remplissage du champ).
    let onPick: (String) -> Void

    init(onPick: @escaping (String) -> Void) {
        self.onPick = onPick
    }

    var body: some View {
        NavigationStack {
            Group {
                if savedUsernames.usernames.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "bookmark.slash")
                            .font(.system(size: 44))
                            .foregroundStyle(.secondary)
                        Text(String(localized: "option.savedFriends.empty"))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 60)
                } else {
                    List {
                        ForEach(savedUsernames.usernames, id: \.self) { name in
                            HStack {
                                Image(systemName: "person.fill")
                                    .foregroundStyle(AppConstants.kofiBlue)
                                Text(name)
                                    .font(.body.weight(.medium))
                                    .textInputAutocapitalization(.never)
                                Spacer()
                                Button {
                                    onPick(name)
                                    dismiss()
                                } label: {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                }
                                .buttonStyle(.plain)
                                Button(role: .destructive) {
                                    savedUsernames.remove(name)
                                } label: {
                                    Image(systemName: "trash")
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle(String(localized: "option.savedFriends"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(String(localized: "button.cancel")) { dismiss() }
                }
            }
        }
    }
}

// MARK: - WebView reCAPTCHA (visible pendant la génération du token)

/// Présente le WKWebView du provider, chargé de la vraie page Snapchat, pour
/// que reCAPTCHA initialise correctement et génère un token valide.
struct RecaptchaWebView: UIViewControllerRepresentable {
    let provider: RecaptchaTokenProvider

    func makeUIViewController(context: Context) -> RecaptchaWebViewController {
        RecaptchaWebViewController(provider: provider)
    }

    func updateUIViewController(_ vc: RecaptchaWebViewController, context: Context) {}
}

final class RecaptchaWebViewController: UIViewController {
    private let provider: RecaptchaTokenProvider

    init(provider: RecaptchaTokenProvider) {
        self.provider = provider
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .fullScreen
        title = "Snapchat"
    }

    @available(iOS 16.0, *)
    override func traitCollectionDidChange(from previousTraitCollection: UITraitCollection?) {
        // Adapte le bar si nécessaire
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        guard let wv = provider.webView else { return }
        wv.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(wv)
        NSLayoutConstraint.activate([
            wv.topAnchor.constraint(equalTo: view.topAnchor),
            wv.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            wv.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            wv.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
        // Le chargement de la page est déjà déclenché par fetchToken.
    }

    @objc required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
