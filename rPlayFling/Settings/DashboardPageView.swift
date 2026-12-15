import SwiftUI

struct DashboardPageView: View {
    @AppStorage("rPlayFling.startTab") private var startTab: String = "browse"
    @AppStorage("rPlayFling.blockAds") private var blockAds: Bool = true
    @AppStorage("rPlayFling.carScreenSize") private var carScreenSize: String = "fill"
    @AppStorage("rPlayFling.defaultSearchEngine") private var searchEngine: String = "google"
    @AppStorage("rPlayFling.audioOnly") private var audioOnly: Bool = false
    @AppStorage("rPlayFling.desktopSite") private var desktopSite: Bool = false

    var body: some View {
        NavigationView {
            Form {
                LicenseSection()

                Section("Car Screen") {
                    Picker("Start Tab", selection: $startTab) {
                        Text("Browse").tag("browse")
                        Text("Cast").tag("cast")
                        Text("Channels").tag("channels")
                    }
                    Picker("Car Screen Size", selection: $carScreenSize) {
                        Text("Fill Screen").tag("fill")
                        Text("Fit Screen").tag("fit")
                        Text("Zoom").tag("zoom")
                    }
                }

                Section("Browser") {
                    Picker("Default Search", selection: $searchEngine) {
                        Text("Google").tag("google")
                        Text("DuckDuckGo").tag("duckduckgo")
                        Text("Bing").tag("bing")
                        Text("Brave").tag("brave")
                    }
                    Toggle("Block Ads & Trackers", isOn: $blockAds)
                    Toggle("Desktop Site", isOn: $desktopSite)
                }

                Section("Playback") {
                    Toggle("Audio Only Mode", isOn: $audioOnly)
                }

                Section("Cast") {
                    NavigationLink("Connected Devices") {
                        CastDevicesView()
                    }
                }

                Section("Parking") {
                    ParkingSection()
                }

                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(appVersion)
                            .foregroundColor(.secondary)
                    }
                    NavigationLink("Diagnostics") {
                        DiagnosticsView()
                    }
                    NavigationLink("Help") {
                        HelpView()
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let v = info?["CFBundleShortVersionString"] as? String ?? "?"
        let b = info?["CFBundleVersion"] as? String ?? "?"
        return "\(v) (\(b))"
    }
}

struct LicenseSection: View {
    @ObservedObject private var license = CarTubeLicense.shared
    @State private var confirmLogout = false
    @State private var loggingOut = false

    var body: some View {
        Section {
            HStack {
                Text("Key")
                Spacer()
                Text(license.maskedKey)
                    .font(.system(.body, design: .monospaced))
                    .foregroundColor(.secondary)
            }
            HStack {
                Text("Hạn dùng")
                Spacer()
                Text(expiryText)
                    .foregroundColor(.secondary)
            }
            Button(role: .destructive) {
                confirmLogout = true
            } label: {
                HStack {
                    Text("Đăng xuất key")
                    Spacer()
                    if loggingOut { ProgressView() }
                }
            }
            .disabled(loggingOut)
        } header: {
            Text("Bản quyền")
        } footer: {
            Text("Đăng xuất để gỡ key khỏi máy này, sau đó có thể nhập key trên máy khác.")
        }
        .confirmationDialog("Đăng xuất key \(license.maskedKey)?",
                            isPresented: $confirmLogout, titleVisibility: .visible) {
            Button("Đăng xuất key", role: .destructive) {
                loggingOut = true
                Task {
                    await license.deactivate()
                    loggingOut = false
                }
            }
            Button("Huỷ", role: .cancel) {}
        } message: {
            Text("Máy này sẽ cần nhập lại key để dùng tiếp.")
        }
    }

    private var expiryText: String {
        guard let info = license.info else { return "" }
        if info.expiresAt == nil || license.isPerpetual(info) { return "Vĩnh viễn" }
        return info.expiresAt!.formatted(date: .abbreviated, time: .omitted)
    }
}

struct ParkingSection: View {
    @ObservedObject private var parking = ParkingStore.shared

    var body: some View {
        if let location = parking.parkedLocation {
            Button(action: { parking.openInMaps() }) {
                HStack {
                    Image(systemName: "car.fill")
                        .foregroundColor(.blue)
                    VStack(alignment: .leading) {
                        Text("Show Parked Car")
                        if let date = parking.parkedDate {
                            Text("Saved \(date, style: .relative) ago")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    Spacer()
                    Image(systemName: "arrow.triangle.turn.up.right.circle")
                        .foregroundColor(.secondary)
                }
            }
            Button(role: .destructive, action: { parking.clearParking() }) {
                Text("Clear Parking Location")
            }
        } else {
            Text("No parking location saved")
                .foregroundColor(.secondary)
        }
    }
}

struct CastDevicesView: View {
    @ObservedObject private var castService = CastReceiverService.shared

    var body: some View {
        List {
            Section("Discovered") {
                if castService.discoveredReceivers.isEmpty {
                    Text("Searching...")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(castService.discoveredReceivers) { receiver in
                        HStack {
                            Image(systemName: receiverIcon(receiver.type))
                            Text(receiver.name)
                            Spacer()
                            if castService.connectedReceiver?.id == receiver.id {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.green)
                            }
                        }
                        .onTapGesture {
                            castService.connect(to: receiver)
                        }
                    }
                }
            }
        }
        .navigationTitle("Cast Devices")
        .onAppear { castService.startDiscovery() }
        .onDisappear { castService.stopDiscovery() }
    }

    private func receiverIcon(_ type: CastReceiver.CastReceiverType) -> String {
        switch type {
        case .chromecast: return "play.tv"
        case .airplay: return "airplayvideo"
        case .dlna: return "tv"
        case .fcast: return "play.rectangle"
        }
    }
}

struct DiagnosticsView: View {
    @State private var logs: [String] = []

    var body: some View {
        List(logs, id: \.self) { log in
            Text(log).font(.caption.monospaced())
        }
        .navigationTitle("Diagnostics")
        .onAppear {
            logs = AppLogger.shared.recentLogs()
        }
    }
}
