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

    /// Hook JS : surcharge `fetch` et `XMLHttpRequest` pour renvoyer à Swift le
    /// corps des réponses WeezPay utiles (`/history` et la config du widget), puis
    /// **auto-pagine** l'historique. WeezPay ne renvoie que 5 lignes par défaut ;
    /// on rejoue donc `/history?limit=…&offset=…` depuis le contexte de la page,
    /// avec ses propres en-têtes d'auth (`Authorization`) — qui ne quittent jamais
    /// la WebView — jusqu'à épuisement. Idempotent (`__tpHooked`).
    private static let hookScript = """
    (function() {
      if (window.__tpHooked) { return; }
      window.__tpHooked = true;
      function post(url, body) {
        try {
          window.webkit.messageHandlers.wallet.postMessage({ url: String(url), body: String(body) });
        } catch (e) {}
      }
      function isNemo(u) { return typeof u === 'string' && u.indexOf('api.nemopay.net') !== -1; }
      function isHistory(u) { return isNemo(u) && u.indexOf('/history') !== -1; }
      function isConfig(u) { return isNemo(u) && /\\/widgets\\/[^\\/?]+(\\?[^\\/]*)?$/.test(u); }
      function isTarget(u) { return isHistory(u) || isConfig(u); }

      var paginated = false;
      function fetchAll(historyUrl, headers) {
        if (paginated) { return; }
        paginated = true;
        var base = historyUrl.split('#')[0].split('?')[0];
        var limit = 200;
        function page(offset) {
          var url = base + '?limit=' + limit + '&offset=' + offset;
          fetch(url, { method: 'GET', headers: headers })
            .then(function(r) { return r.text(); })
            .then(function(t) {
              post(url, t);
              var arr = null;
              try { arr = JSON.parse(t); } catch (e) {}
              if (Array.isArray(arr) && arr.length >= limit && offset + limit < 5000) {
                page(offset + limit);
              }
            })
            .catch(function() {});
        }
        page(0);
      }

      var originalFetch = window.fetch;
      if (originalFetch) {
        window.fetch = function(input, init) {
          var url = (typeof input === 'string') ? input : (input && input.url);
          var headers = {};
          try {
            var h = (init && init.headers) || (input && input.headers);
            if (h) {
              if (h.forEach) { h.forEach(function(val, key) { headers[key] = val; }); }
              else { for (var k in h) { headers[k] = h[k]; } }
            }
          } catch (e) {}
          return originalFetch.apply(this, arguments).then(function(response) {
            try {
              if (isTarget(url)) { response.clone().text().then(function(text) { post(url, text); }).catch(function() {}); }
              if (isHistory(url)) { fetchAll(url, headers); }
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
          var hdrs = {};
          var originalOpen = xhr.open;
          xhr.open = function(method, u) { requestUrl = u; return originalOpen.apply(xhr, arguments); };
          var originalSet = xhr.setRequestHeader;
          xhr.setRequestHeader = function(k, v) { try { hdrs[k] = v; } catch (e) {} return originalSet.apply(xhr, arguments); };
          xhr.addEventListener('load', function() {
            try {
              if (isTarget(requestUrl)) { post(requestUrl, xhr.responseText); }
              if (isHistory(requestUrl)) { fetchAll(requestUrl, hdrs); }
            } catch (e) {}
          });
          return xhr;
        };
      }
    })();
    """
}
