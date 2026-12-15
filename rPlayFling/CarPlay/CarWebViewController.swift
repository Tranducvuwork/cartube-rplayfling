import UIKit
import WebKit
import CarPlay
import Combine

class CarWebViewController: UIViewController {
    private var webView: WKWebView!
    private var scrollBar: CarScrollBar!
    private var keyboardView: CarKeyboardView!
    private var videoBarView: CarVideoBarView!
    private var drivingOverlay: UIView!
    private var drivingCancellable: AnyCancellable?

    private let coordinator: TabWebViewCoordinator
    private var currentURL: URL?

    init() {
        coordinator = TabWebViewCoordinator()
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupWebView()
        setupScrollBar()
        setupVideoBar()
        setupKeyboard()
        setupDrivingOverlay()
        loadStartPage()
        observeDriving()
    }

    private func setupWebView() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.allowsPictureInPictureMediaPlayback = true

        // Inject media sniffer
        let snifferScript = WKUserScript(
            source: mediaSnifferJS,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        )
        config.userContentController.addUserScript(snifferScript)

        let weakHandler = WeakScriptHandler(delegate: coordinator)
        config.userContentController.add(weakHandler, name: "pageMediaSniffer")
        config.userContentController.add(weakHandler, name: "carKeyboard")

        webView = WKWebView(frame: view.bounds, configuration: config)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.navigationDelegate = coordinator
        webView.uiDelegate = coordinator
        webView.scrollView.delegate = coordinator
        coordinator.webView = webView

        view.addSubview(webView)
    }

    private func setupScrollBar() {
        scrollBar = CarScrollBar(scrollView: webView.scrollView)
        scrollBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollBar)
        NSLayoutConstraint.activate([
            scrollBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -4),
            scrollBar.topAnchor.constraint(equalTo: view.topAnchor),
            scrollBar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            scrollBar.widthAnchor.constraint(equalToConstant: 8)
        ])
    }

    private func setupVideoBar() {
        videoBarView = CarVideoBarView()
        videoBarView.translatesAutoresizingMaskIntoConstraints = false
        videoBarView.isHidden = true
        view.addSubview(videoBarView)
        NSLayoutConstraint.activate([
            videoBarView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            videoBarView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            videoBarView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            videoBarView.heightAnchor.constraint(equalToConstant: 60)
        ])
    }

    private func setupKeyboard() {
        keyboardView = CarKeyboardView()
        keyboardView.translatesAutoresizingMaskIntoConstraints = false
        keyboardView.isHidden = true
        view.addSubview(keyboardView)
        NSLayoutConstraint.activate([
            keyboardView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            keyboardView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            keyboardView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            keyboardView.heightAnchor.constraint(equalToConstant: 200)
        ])
    }

    private func setupDrivingOverlay() {
        drivingOverlay = UIView(frame: view.bounds)
        drivingOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        drivingOverlay.backgroundColor = UIColor.black.withAlphaComponent(0.85)
        drivingOverlay.isHidden = true

        let label = UILabel()
        label.text = "⚠️ Vui lòng dừng xe trước khi sử dụng\nUse the browser only while safely parked, never while driving."
        label.textColor = .white
        label.font = .systemFont(ofSize: 18, weight: .semibold)
        label.numberOfLines = 0
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        drivingOverlay.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: drivingOverlay.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: drivingOverlay.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: drivingOverlay.leadingAnchor, constant: 32),
            label.trailingAnchor.constraint(equalTo: drivingOverlay.trailingAnchor, constant: -32)
        ])
        view.addSubview(drivingOverlay)
    }

    private func observeDriving() {
        drivingCancellable = DrivingDetector.shared.$isDriving
            .receive(on: DispatchQueue.main)
            .sink { [weak self] driving in
                guard let self else { return }
                self.drivingOverlay.isHidden = !driving
                self.webView.isUserInteractionEnabled = !driving
            }
    }

    private func loadStartPage() {
        if let startURL = URL(string: "https://google.com") {
            webView.load(URLRequest(url: startURL))
        }
    }

    func navigate(to urlString: String) {
        var str = urlString.trimmingCharacters(in: .whitespaces)
        if !str.hasPrefix("http://") && !str.hasPrefix("https://") {
            str = "https://\(str)"
        }
        guard let url = URL(string: str) else { return }
        currentURL = url
        webView.load(URLRequest(url: url))
    }

    private var mediaSnifferJS: String {
        """
        (function() {
          function post(m) {
            try {
              window.webkit.messageHandlers.pageMediaSniffer.postMessage(m);
            } catch(e) {}
          }
          var origOpen = XMLHttpRequest.prototype.open;
          XMLHttpRequest.prototype.open = function(method, url) {
            if (url && (url.includes('.m3u8') || url.includes('.mpd') || url.includes('.mp4'))) {
              post({ type: 'xhr', url: url });
            }
            return origOpen.apply(this, arguments);
          };
          var origFetch = window.fetch;
          window.fetch = function(input, init) {
            var url = typeof input === 'string' ? input : input.url;
            if (url && (url.includes('.m3u8') || url.includes('.mpd') || url.includes('.mp4'))) {
              post({ type: 'fetch', url: url });
            }
            return origFetch.apply(this, arguments);
          };
        })();
        """
    }
}
