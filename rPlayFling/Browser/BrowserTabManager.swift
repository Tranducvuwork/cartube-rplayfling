import WebKit
import Combine

struct BrowserTab: Identifiable {
    let id = UUID()
    var title: String
    var url: URL?
    var favicon: UIImage?
    var isLoading: Bool = false
    var canGoBack: Bool = false
    var canGoForward: Bool = false
}

@MainActor
class BrowserTabManager: ObservableObject {
    static let shared = BrowserTabManager()

    @Published var tabs: [BrowserTab] = []
    @Published var activeTabIndex: Int = 0
    @Published var isIncognito: Bool = false

    private(set) var webViews: [UUID: WKWebView] = [:]

    private init() {
        addNewTab()
    }

    var activeTab: BrowserTab? {
        guard activeTabIndex < tabs.count else { return nil }
        return tabs[activeTabIndex]
    }

    var activeWebView: WKWebView? {
        guard let tab = activeTab else { return nil }
        return webViews[tab.id]
    }

    func addNewTab(url: URL? = nil) {
        let tab = BrowserTab(title: "New Tab", url: url)
        tabs.append(tab)
        activeTabIndex = tabs.count - 1
        let wv = createWebView(for: tab)
        webViews[tab.id] = wv
        if let url = url {
            wv.load(URLRequest(url: url))
        }
    }

    func closeTab(at index: Int) {
        guard index < tabs.count else { return }
        let tab = tabs[index]
        webViews.removeValue(forKey: tab.id)
        tabs.remove(at: index)
        if activeTabIndex >= tabs.count {
            activeTabIndex = max(0, tabs.count - 1)
        }
        if tabs.isEmpty {
            addNewTab()
        }
    }

    func activateTab(at index: Int) {
        guard index < tabs.count else { return }
        activeTabIndex = index
    }

    func navigate(to urlString: String) {
        var str = urlString.trimmingCharacters(in: .whitespaces)
        if str.isEmpty { return }

        // Detect if search query or URL
        let isURL = str.hasPrefix("http://") || str.hasPrefix("https://") || str.contains(".")
        if !isURL {
            str = "https://www.google.com/search?q=\(str.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? str)"
        } else if !str.hasPrefix("http://") && !str.hasPrefix("https://") {
            str = "https://\(str)"
        }

        guard let url = URL(string: str) else { return }
        activeWebView?.load(URLRequest(url: url))
        if var tab = activeTab {
            tab.url = url
            tabs[activeTabIndex] = tab
        }
    }

    func goBack() { activeWebView?.goBack() }
    func goForward() { activeWebView?.goForward() }
    func reload() { activeWebView?.reload() }
    func stopLoading() { activeWebView?.stopLoading() }

    private func createWebView(for tab: BrowserTab) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.allowsPictureInPictureMediaPlayback = true
        if isIncognito {
            config.websiteDataStore = .nonPersistent()
        }
        let wv = WKWebView(frame: .zero, configuration: config)
        return wv
    }

    func updateTab(_ tab: BrowserTab) {
        guard let idx = tabs.firstIndex(where: { $0.id == tab.id }) else { return }
        tabs[idx] = tab
    }
}
