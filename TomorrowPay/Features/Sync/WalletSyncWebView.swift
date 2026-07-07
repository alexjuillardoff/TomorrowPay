import SwiftUI
import WebKit

/// `WKWebView` qui charge la page bracelets Tomorrowland et **capte au vol** les
/// réponses JSON de l'API WeezPay, sans jamais manipuler l'authentification :
/// un user script injecté au `documentStart` (dans toutes les frames, y compris
/// l'iframe du widget) surcharge `fetch` et `XMLHttpRequest` pour renvoyer à
/// Swift le corps des réponses `/history`. La session de connexion persiste
/// (data store par défaut) — pas de re-login à chaque synchro.
struct WalletSyncWebView: UIViewRepresentable {
    let url: URL
    /// Appelé sur le main thread avec (url captée, corps JSON).
    let onCapture: (String, String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onCapture: onCapture)
    }

    func makeUIView(context: Context) -> WKWebView {
        let controller = WKUserContentController()
        controller.add(context.coordinator, name: "wallet")
        controller.addUserScript(
            WKUserScript(source: Self.hookScript, injectionTime: .atDocumentStart, forMainFrameOnly: false)
        )

        let config = WKWebViewConfiguration()
        config.userContentController = controller
        config.websiteDataStore = .default() // persiste cookies / session de login

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKScriptMessageHandler {
        private let onCapture: (String, String) -> Void

        init(onCapture: @escaping (String, String) -> Void) {
            self.onCapture = onCapture
        }

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard
                let payload = message.body as? [String: Any],
                let url = payload["url"] as? String,
                let body = payload["body"] as? String
            else { return }
            onCapture(url, body)
        }
    }

    /// Hook JS : surcharge `fetch` et `XMLHttpRequest` pour renvoyer le corps des
    /// réponses de l'API WeezPay. Idempotent (`__tpHooked`).
    private static let hookScript = """
    (function() {
      if (window.__tpHooked) { return; }
      window.__tpHooked = true;
      function post(url, body) {
        try {
          window.webkit.messageHandlers.wallet.postMessage({ url: String(url), body: String(body) });
        } catch (e) {}
      }
      function isTarget(u) {
        return typeof u === 'string'
          && u.indexOf('api.nemopay.net') !== -1
          && (u.indexOf('/history') !== -1 || u.indexOf('/wallets') !== -1);
      }
      var originalFetch = window.fetch;
      if (originalFetch) {
        window.fetch = function(input, init) {
          var url = (typeof input === 'string') ? input : (input && input.url);
          return originalFetch.apply(this, arguments).then(function(response) {
            try {
              if (isTarget(url)) {
                response.clone().text().then(function(text) { post(url, text); }).catch(function() {});
              }
            } catch (e) {}
            return response;
          });
        };
      }
      var OriginalXHR = window.XMLHttpRequest;
      if (OriginalXHR) {
        window.XMLHttpRequest = function() {
          var xhr = new OriginalXHR();
          var requestUrl = null;
          var originalOpen = xhr.open;
          xhr.open = function(method, u) { requestUrl = u; return originalOpen.apply(xhr, arguments); };
          xhr.addEventListener('load', function() {
            try { if (isTarget(requestUrl)) { post(requestUrl, xhr.responseText); } } catch (e) {}
          });
          return xhr;
        };
      }
    })();
    """
}
