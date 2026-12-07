import Foundation
import WebKit

/// Fournisseur de token reCAPTCHA valide (v3) via un WKWebView minimal.
///
/// Le formulaire web Snapchat est protégé par reCAPTCHA v3 : Snapchat ne traite
/// un ticket que si le payload contient un `g-recaptcha-response` **valide**,
/// généré par le JavaScript reCAPTCHA s'exécutant dans un navigateur. Une app
/// native ne peut pas produire ce token seule. On charge donc le script reCAPTCHA
/// (sitekey Snapchat) dans un WKWebView, on exécute `grecaptcha.execute`, et on
/// récupère le token via un message JSBridge. Le WebView ne sert **qu'à cela** :
/// l'UI reste native SwiftUI et tous les champs du formulaire sont pré-remplis
/// côté app (soumise via l'API JSON Zendesk).
final class RecaptchaTokenProvider: ObservableObject {
    /// Token reCAPTCHA valide (ou nil si échec / expiré).
    @Published private(set) var token: String?

    private var webView: WKWebView?
    private var scriptHandler: WKScriptMessageHandler?
    private let siteKey = AppConstants.recaptchaSiteKey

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

        webView = WKWebView(frame: .zero, configuration: config)
    }

    /// Exécute reCAPTCHA v3 et retourne le token via le callback.
    /// - Parameter completion: appelé avec le token valide, ou une erreur.
    func fetchToken(completion: @escaping (String?) -> Void) {
        token = nil
        guard let webView = webView else {
            completion(nil)
            return
        }

        // Recharge le HTML (réinitialise l'état entre deux appels).
        webView.loadHTMLString(recaptchaHTML, baseURL: nil)

        var done = false
        func finish(_ t: String?) {
            if done { return }
            done = true
            completion(t)
        }

        // Timeout : après 25s, on donne quand même ce qu'on a (probablement nil).
        let timeoutItem = DispatchWorkItem { [weak self] in
            finish(self?.token)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 25.0, execute: timeoutItem)

        // Poll : vérifie toutes les 1s si le token est arrivé.
        let poll = DispatchSource.makeTimerSource(queue: .main)
        poll.schedule(deadline: .now() + 2.0, repeating: DispatchTimeInterval.seconds(1))
        poll.setEventHandler { [weak self] in
            if let t = self?.token {
                poll.cancel()
                timeoutItem.cancel()
                finish(t)
            }
        }
        poll.resume()
    }

    private func handleToken(_ token: String) {
        self.token = token
    }

    // MARK: - HTML reCAPTCHA v3

    private var recaptchaHTML: String {
        let escapedKey = siteKey
        return """
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="utf-8">
            <meta name="viewport" content="width=device-width, initial-scale=1">
            <title>reCAPTCHA</title>
            <script src="https://www.google.com/recaptcha/api.js?render=\(escapedKey)" async defer></script>
            <style>body{margin:0;font-family:-apple-system,sans-serif;background:#f5f5f5;}</style>
        </head>
        <body>
            <script>
            function sendToken(t) {
                try { window.webkit.messageHandlers.recaptcha.postMessage(t); } catch(e) {}
            }
            function run() {
                try {
                    grecaptcha.execute("\(escapedKey)", {action: 'submit'}).then(function(response) {
                        sendToken(response);
                    }).catch(function(e) {
                        sendToken('__ERROR__:' + (e && e.message ? e.message : 'failed'));
                    });
                } catch(e) {
                    sendToken('__ERROR__:' + (e && e.message ? e.message : 'failed'));
                }
            }
            // Le script est chargé async ; on réessaie jusqu'à ce que grecaptcha soit disponible.
            var tries = 0;
            function wait() {
                if (window.grecaptcha && typeof window.grecaptcha.execute === 'function') {
                    run();
                } else if (tries < 40) {
                    tries++;
                    setTimeout(wait, 250);
                } else {
                    sendToken('__ERROR__:timeout');
                }
            }
            if (document.readyState === 'complete') { wait(); }
            else { window.addEventListener('load', wait); }
            </script>
        </body>
        </html>
        """
    }
}

/// Handler JSBridge : reçoit le token reCAPTCHA posté par le HTML.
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
