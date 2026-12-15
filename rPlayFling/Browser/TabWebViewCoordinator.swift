import WebKit
import UIKit

class TabWebViewCoordinator: NSObject {
    weak var webView: WKWebView?
    var onMediaFound: ((URL, String) -> Void)?

    // Detected media streams from page
    var detectedStreams: [(url: URL, type: String)] = []
}

extension TabWebViewCoordinator: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        detectedStreams = []
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        AppLogger.shared.log("Page loaded: \(webView.url?.absoluteString ?? "")")
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        AppLogger.shared.log("Navigation error: \(error.localizedDescription)")
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }
        let urlStr = url.absoluteString.lowercased()
        if urlStr.hasSuffix(".m3u8") || urlStr.hasSuffix(".mpd") {
            onMediaFound?(url, urlStr.hasSuffix(".m3u8") ? "hls" : "dash")
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if let url = navigationAction.request.url {
            Task { @MainActor in BrowserTabManager.shared.addNewTab(url: url) }
        }
        return nil
    }
}

extension TabWebViewCoordinator: WKUIDelegate {
    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping () -> Void
    ) {
        completionHandler()
    }
}

extension TabWebViewCoordinator: WKScriptMessageHandler {
    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        guard message.name == "pageMediaSniffer",
              let body = message.body as? [String: Any],
              let urlStr = body["url"] as? String,
              let url = URL(string: urlStr)
        else { return }

        let type = body["type"] as? String ?? "unknown"
        detectedStreams.append((url: url, type: type))
        onMediaFound?(url, type)
    }
}

extension TabWebViewCoordinator: UIScrollViewDelegate {}
