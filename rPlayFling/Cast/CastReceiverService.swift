import Foundation
import Network
import Combine

struct CastReceiver: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let address: String
    let type: CastReceiverType
    var isConnected: Bool = false

    enum CastReceiverType {
        case chromecast, airplay, dlna, fcast
    }
}

@MainActor
class CastReceiverService: NSObject, ObservableObject {
    static let shared = CastReceiverService()

    @Published var discoveredReceivers: [CastReceiver] = []
    @Published var connectedReceiver: CastReceiver?
    @Published var isCasting: Bool = false

    private var browser: NWBrowser?
    private var chromecastBrowser: NWBrowser?
    private var dlnaManager = DLNAManager()
    private var airPlayManager = AirPlayManager()

    override private init() {
        super.init()
    }

    func startDiscovery() {
        startChromecastDiscovery()
        dlnaManager.startDiscovery { [weak self] receivers in
            Task { @MainActor in
                self?.merge(receivers: receivers)
            }
        }
    }

    func stopDiscovery() {
        browser?.cancel()
        chromecastBrowser?.cancel()
        dlnaManager.stopDiscovery()
    }

    func connect(to receiver: CastReceiver) {
        disconnect()
        var updated = receiver
        updated.isConnected = true
        connectedReceiver = updated
        isCasting = false
        AppLogger.shared.log("Connected to receiver: \(receiver.name)")
    }

    func disconnect() {
        connectedReceiver = nil
        isCasting = false
    }

    func castURL(_ url: URL, title: String = "") {
        guard let receiver = connectedReceiver else { return }
        isCasting = true
        switch receiver.type {
        case .chromecast:
            castToChromecast(url: url, receiver: receiver, title: title)
        case .airplay:
            airPlayManager.cast(url: url)
        case .dlna:
            dlnaManager.cast(url: url, to: receiver)
        case .fcast:
            castToFcast(url: url, receiver: receiver, title: title)
        }
    }

    private func startChromecastDiscovery() {
        let params = NWParameters()
        params.includePeerToPeer = true
        chromecastBrowser = NWBrowser(for: .bonjourWithTXTRecord(type: "_googlecast._tcp", domain: nil), using: params)
        chromecastBrowser?.browseResultsChangedHandler = { [weak self] results, _ in
            Task { @MainActor in
                guard let self = self else { return }
                let receivers = results.compactMap { result -> CastReceiver? in
                    guard case let .service(name, _, _, _) = result.endpoint else { return nil }
                    return CastReceiver(name: name, address: "", type: .chromecast)
                }
                self.merge(receivers: receivers)
            }
        }
        chromecastBrowser?.start(queue: .main)
    }

    private func merge(receivers: [CastReceiver]) {
        for receiver in receivers {
            if !discoveredReceivers.contains(where: { $0.name == receiver.name && $0.type == receiver.type }) {
                discoveredReceivers.append(receiver)
            }
        }
    }

    private func castToChromecast(url: URL, receiver: CastReceiver, title: String) {
        AppLogger.shared.log("Casting to Chromecast \(receiver.name): \(url)")
    }

    private func castToFcast(url: URL, receiver: CastReceiver, title: String) {
        AppLogger.shared.log("Casting via fcast to \(receiver.name): \(url)")
    }
}
