import Foundation
import WebKit

/// Fournisseur de token reCAPTCHA valide (v3) via un WKWebView.
///
/// Le formulaire web Snapchat est protégé par reCAPTCHA v3 : Snapchat ne traite
/// un ticket que si le payload contient un `g-recaptcha-response` **valide**,
/// généré par le JavaScript reCAPTCHA s'exécutant dans un navigateur. Une app
/// native ne peut pas produire ce token seule. On charge donc la **vraie page
/// de formulaire Snapchat** dans un WKWebView : l'origine est alors
/// `help.snapchat.com` (valide), reCAPTCHA s'initialise et `grecaptcha.execute`
/// génère un token que Snapchat accepte. Le WebView ne sert **qu'à générer le
/// token** : l'UI reste native SwiftUI et tous les champs du formulaire sont
/// pré-remplis côté app (soumise via l'API JSON Zendesk).
final class RecaptchaTokenProvider: ObservableObject {
    /// Token reCAPTCHA valide (ou nil si échec / expiré).
    @Published private(set) var token: String?

    /// Le WKWebView, exposé pour que l'UI puisse le présenter (visible) pendant
    /// la génération du token. reCAPTCHA n'initialise pas correctement sur une
    /// origine `about:blank` (loadHTMLString) : la page réelle doit être chargée.
    @Published var webView: WKWebView?

    private var scriptHandler: WKScriptMessageHandler?
    private let siteKey = AppConstants.recaptchaSiteKey

    private var pendingCompletion: ((String?) -> Void)?
    private var timeoutItem: DispatchWorkItem?
    private var done = false

    init() {
        setupWebView()
    }

    private func setupWebView() {
        let config = WKWebViewConfiguration()
        let handler = RecaptchaMessageHandler { [weak self] token in
            self?.handleToken(token)
        }
        scriptHandler = handler
        config.userContentController.add(handler, name: "recaptcha")
        config.preferences.javaScriptEnabled = true
        config.preferences.javaScriptCanOpenWindowsAutomatically = false

        let wv = WKWebView(frame: .zero, configuration: config)
        wv.isHidden = false
        webView = wv
    }

    /// Génère un token reCAPTCHA valide en chargeant la vraie page Snapchat.
    /// Le WebView doit être présenté (visible) pendant l'appel pour que
    /// reCAPTCHA se charge correctement.
    /// - Parameter completion: appelé avec le token valide, ou une erreur.
    func fetchToken(completion: @escaping (String?) -> Void) {
        token = nil
        done = false
        pendingCompletion = completion

        guard let webView = webView else {
            finish(nil)
            return
        }
        let url = AppConstants.formURL

        // Charge la VRAIE page de formulaire Snapchat : l'origine est
        // help.snapchat.com, valide pour reCAPTCHA v3 (contrairement à
        // loadHTMLString qui donne about:blank → token invalide).
        webView.load(URLRequest(url: url))

        // Timeout : après 30s, on donne quand même ce qu'on a (probablement nil).
        timeoutItem = DispatchWorkItem { [weak self] in
            self?.finish(self?.token)
        }
        if let ti = timeoutItem {
            DispatchQueue.main.asyncAfter(deadline: .now() + 30.0, execute: ti)
        }

        // Poll : vérifie si grecaptcha est disponible, puis exécute.
        attemptExecute()
    }

    /// Vérifie si grecaptcha est chargé sur la page ; si oui, exécute, sinon
    /// réessaie après 1s.
    private func attemptExecute() {
        guard let webView = webView, !done else { return }
        webView.evaluateJavaScript(
            "typeof grecaptcha !== 'undefined' && typeof grecaptcha.execute === 'function'"
        ) { [weak self] result, _ in
            guard let self = self, !self.done else { return }
            if let ok = result as? Bool, ok {
                self.executeGrecaptcha()
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    self.attemptExecute()
                }
            }
        }
    }

    /// Exécute grecaptcha.execute sur la page chargée. Le token est récupéré
    /// via le messageHandler "recaptcha" (callback handleToken).
    private func executeGrecaptcha() {
        guard let webView = webView, !done else { return }
        let js = """
        grecaptcha.execute('\(siteKey)', {action: 'submit'}).then(function(r) {
            window.webkit.messageHandlers.recaptcha.postMessage(r);
        }).catch(function(e) {
            window.webkit.messageHandlers.recaptcha.postMessage('__ERROR__:' + (e && e.message ? e.message : 'failed'));
        });
        """
        webView.evaluateJavaScript(js) { _, _ in
            // Le token arrive via handleToken ; on ne termine pas ici.
        }
    }

    private func finish(_ t: String?) {
        if done { return }
        done = true
        timeoutItem?.cancel()
        let c = pendingCompletion
        pendingCompletion = nil
        c?(t)
    }

    private func handleToken(_ token: String) {
        self.token = token
        finish(token)
    }
}

/// Handler JSBridge : reçoit le token reCAPTCHA posté par la page.
private final class RecaptchaMessageHandler: NSObject, WKScriptMessageHandler {
    let callback: (String) -> Void
    init(callback: @escaping (String) -> Void) {
        self.callback = callback
    }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? String else { return }
        callback(body)
    }
}
