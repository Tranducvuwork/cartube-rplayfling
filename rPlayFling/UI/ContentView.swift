import SwiftUI
import WebKit

struct ContentView: View {
    @StateObject private var license = CarTubeLicense.shared
    @State private var selectedTab: Tab = .browse
    @ObservedObject private var tabManager = BrowserTabManager.shared
    @ObservedObject private var castService = CastReceiverService.shared

    enum Tab: String, CaseIterable {
        case browse = "Browse"
        case cast = "Cast"
        case channels = "Channels"
        case photos = "Photos"
        case settings = "Settings"

        var icon: String {
            switch self {
            case .browse: return "globe"
            case .cast: return "play.tv"
            case .channels: return "list.bullet"
            case .photos: return "photo.on.rectangle"
            case .settings: return "gear"
            }
        }
    }

    var body: some View {
        if !license.isActivated {
            CarTubeLoginView()
        } else {
        mainTabs
        }
    }

    private var mainTabs: some View {
        TabView(selection: $selectedTab) {
            BrowserMainView()
                .tabItem {
                    Label("Browse", systemImage: "globe")
                }
                .tag(Tab.browse)

            CastMainView()
                .tabItem {
                    Label("Cast", systemImage: "play.tv")
                }
                .tag(Tab.cast)

            PlaylistDashboardView()
                .tabItem {
                    Label("Channels", systemImage: "list.bullet")
                }
                .tag(Tab.channels)

            LocalPhotosView()
                .tabItem {
                    Label("Photos", systemImage: "photo.on.rectangle")
                }
                .tag(Tab.photos)

            DashboardPageView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
                .tag(Tab.settings)
        }
    }
}

struct BrowserMainView: View {
    @ObservedObject private var tabManager = BrowserTabManager.shared
    @State private var showBrowser = false

    var body: some View {
        NavigationView {
            Group {
                if tabManager.activeTab?.url == nil {
                    BrowserStartPageView()
                } else {
                    WebViewWrapper()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    BrowserAddressBarCompact()
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    DownloadsToolbarButton()
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            BrowserBottomToolbarView()
        }
    }
}

struct BrowserAddressBarCompact: View {
    @ObservedObject private var tabManager = BrowserTabManager.shared
    @State private var isEditing = false
    @State private var text = ""

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "lock.fill")
                .foregroundColor(.green)
                .imageScale(.small)
            Text(tabManager.activeTab?.url?.host ?? "New Tab")
                .font(.subheadline)
                .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .frame(maxWidth: 250)
        .onTapGesture { isEditing = true }
        .sheet(isPresented: $isEditing) {
            NavigationView {
                Form {
                    TextField("Search or enter URL", text: $text)
                        .onSubmit {
                            tabManager.navigate(to: text)
                            isEditing = false
                        }
                }
                .navigationTitle("Go To")
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Cancel") { isEditing = false }
                    }
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Go") {
                            tabManager.navigate(to: text)
                            isEditing = false
                        }
                    }
                }
            }
        }
    }
}

struct WebViewWrapper: UIViewRepresentable {
    @ObservedObject private var tabManager = BrowserTabManager.shared

    func makeUIView(context: Context) -> WKWebView {
        return tabManager.activeWebView ?? WKWebView()
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if let active = tabManager.activeWebView, active !== webView {
            // Tab switched - done by returning the right view
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, WKNavigationDelegate {
        var parent: WebViewWrapper
        init(_ parent: WebViewWrapper) { self.parent = parent }
    }
}

struct CastMainView: View {
    @ObservedObject private var castService = CastReceiverService.shared
    @State private var urlText = ""

    var body: some View {
        NavigationView {
            List {
                Section("Cast URL") {
                    HStack {
                        TextField("Enter video URL", text: $urlText)
                            .keyboardType(.URL)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                        Button("Cast") {
                            if let url = URL(string: urlText) {
                                castService.castURL(url)
                            }
                        }
                        .disabled(urlText.isEmpty)
                    }
                }

                Section("Devices") {
                    if castService.discoveredReceivers.isEmpty {
                        HStack {
                            ProgressView()
                            Text("Searching for devices...")
                                .foregroundColor(.secondary)
                        }
                    } else {
                        ForEach(castService.discoveredReceivers) { receiver in
                            HStack {
                                Image(systemName: receiver.type == .chromecast ? "play.tv" : "airplayvideo")
                                    .foregroundColor(.blue)
                                VStack(alignment: .leading) {
                                    Text(receiver.name)
                                    Text(receiver.type == .chromecast ? "Chromecast" :
                                         receiver.type == .airplay ? "AirPlay" :
                                         receiver.type == .dlna ? "DLNA" : "fcast")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                if castService.connectedReceiver?.id == receiver.id {
                                    Label("Connected", systemImage: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                        .labelStyle(.iconOnly)
                                }
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                castService.connect(to: receiver)
                            }
                        }
                    }
                }

                if castService.isCasting {
                    Section("Now Casting") {
                        HStack {
                            Image(systemName: "play.fill")
                                .foregroundColor(.green)
                            Text("Casting to \(castService.connectedReceiver?.name ?? "device")")
                            Spacer()
                            Button("Stop") { castService.disconnect() }
                                .foregroundColor(.red)
                        }
                    }
                }
            }
            .navigationTitle("Cast")
            .onAppear { castService.startDiscovery() }
        }
    }
}
