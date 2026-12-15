import Foundation
import Network

class DLNAManager: NSObject {
    private var browser: NWBrowser?
    private var onDiscovery: (([CastReceiver]) -> Void)?

    func startDiscovery(completion: @escaping ([CastReceiver]) -> Void) {
        onDiscovery = completion
        sendSSDPDiscover()
    }

    func stopDiscovery() {
        browser?.cancel()
    }

    func cast(url: URL, to receiver: CastReceiver) {
        setAVTransportURI(url: url, receiverAddress: receiver.address)
    }

    private func sendSSDPDiscover() {
        // SSDP M-SEARCH multicast
        let ssdpAddress = "239.255.255.250"
        let ssdpPort: UInt16 = 1900
        let message = "M-SEARCH * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\nMAN: \"ssdp:discover\"\r\nMX: 3\r\nST: urn:schemas-upnp-org:service:AVTransport:1\r\n\r\n"

        guard let data = message.data(using: .utf8) else { return }

        let connection = NWConnection(
            host: NWEndpoint.Host(ssdpAddress),
            port: NWEndpoint.Port(rawValue: ssdpPort)!,
            using: .udp
        )
        connection.start(queue: .global())
        connection.send(content: data, completion: .contentProcessed { error in
            if let error = error {
                AppLogger.shared.log("SSDP send error: \(error)")
            }
        })
        connection.receiveMessage { [weak self] data, _, _, error in
            guard let data = data, let response = String(data: data, encoding: .utf8) else { return }
            if let receiver = self?.parseSSDPResponse(response) {
                self?.onDiscovery?([receiver])
            }
        }
    }

    private func parseSSDPResponse(_ response: String) -> CastReceiver? {
        let lines = response.components(separatedBy: "\r\n")
        var location = ""
        var name = "DLNA Device"
        for line in lines {
            if line.uppercased().hasPrefix("LOCATION:") {
                location = line.components(separatedBy: ":").dropFirst().joined(separator: ":").trimmingCharacters(in: .whitespaces)
            }
            if line.uppercased().hasPrefix("SERVER:") {
                name = line.components(separatedBy: ":").dropFirst().joined(separator: ":").trimmingCharacters(in: .whitespaces)
            }
        }
        guard !location.isEmpty else { return nil }
        return CastReceiver(name: name, address: location, type: .dlna)
    }

    private func setAVTransportURI(url: URL, receiverAddress: String) {
        // UPnP SetAVTransportURI SOAP action
        let body = """
        <?xml version="1.0"?>
        <s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"
                    s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">
            <s:Body>
                <u:SetAVTransportURI xmlns:u="urn:schemas-upnp-org:service:AVTransport:1">
                    <InstanceID>0</InstanceID>
                    <CurrentURI>\(url.absoluteString)</CurrentURI>
                    <CurrentURIMetaData></CurrentURIMetaData>
                </u:SetAVTransportURI>
            </s:Body>
        </s:Envelope>
        """
        guard let controlURL = URL(string: receiverAddress) else { return }
        var request = URLRequest(url: controlURL)
        request.httpMethod = "POST"
        request.setValue("text/xml; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.setValue("\"urn:schemas-upnp-org:service:AVTransport:1#SetAVTransportURI\"", forHTTPHeaderField: "SOAPAction")
        request.httpBody = body.data(using: .utf8)
        URLSession.shared.dataTask(with: request) { _, _, error in
            if let error = error {
                AppLogger.shared.log("DLNA cast error: \(error)")
            }
        }.resume()
    }
}
