import Foundation
import AVFoundation

// HLS/TS remuxer: proxies HLS streams and rewrites segment URLs for local delivery
class TSHLSRemuxer: NSObject {
    private var server: HLSProxyServer?
    private let port: UInt16

    init(port: UInt16 = 9876) {
        self.port = port
        super.init()
    }

    func start() {
        server = HLSProxyServer(port: port)
        server?.start()
    }

    func stop() {
        server?.stop()
        server = nil
    }

    // Returns a proxied local URL for the given HLS manifest
    func proxyURL(for originalURL: URL) -> URL? {
        guard server != nil else { return nil }
        let encoded = originalURL.absoluteString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return URL(string: "http://localhost:\(port)/hls?url=\(encoded)")
    }
}

// Minimal HTTP proxy server for HLS
private class HLSProxyServer {
    private let port: UInt16
    private var listener: NWListener?

    init(port: UInt16) {
        self.port = port
    }

    func start() {
        do {
            let params = NWParameters.tcp
            listener = try NWListener(using: params, on: NWEndpoint.Port(rawValue: port)!)
            listener?.newConnectionHandler = { [weak self] connection in
                self?.handle(connection: connection)
            }
            listener?.start(queue: .global(qos: .utility))
            AppLogger.shared.log("HLS proxy server started on port \(port)")
        } catch {
            AppLogger.shared.log("HLS proxy server error: \(error)")
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    private func handle(connection: NWConnection) {
        connection.start(queue: .global(qos: .utility))
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, _, _ in
            guard let data = data, let request = String(data: data, encoding: .utf8) else { return }
            self?.processRequest(request, connection: connection)
        }
    }

    private func processRequest(_ request: String, connection: NWConnection) {
        // Parse URL from GET request
        let lines = request.components(separatedBy: "\r\n")
        guard let firstLine = lines.first,
              let urlStr = firstLine.components(separatedBy: " ").dropFirst().first,
              let components = URLComponents(string: urlStr),
              let originalURLStr = components.queryItems?.first(where: { $0.name == "url" })?.value,
              let originalURL = URL(string: originalURLStr)
        else {
            sendError(connection: connection, code: 400)
            return
        }

        // Fetch and rewrite playlist
        fetchAndProxy(url: originalURL, connection: connection)
    }

    private func fetchAndProxy(url: URL, connection: NWConnection) {
        URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            guard let self = self,
                  let data = data,
                  let content = String(data: data, encoding: .utf8)
            else {
                self?.sendError(connection: connection, code: 502)
                return
            }

            let rewritten = self.rewriteM3U8(content, baseURL: url)
            let responseData = rewritten.data(using: .utf8) ?? Data()
            let header = "HTTP/1.1 200 OK\r\nContent-Type: application/x-mpegURL\r\nContent-Length: \(responseData.count)\r\nAccess-Control-Allow-Origin: *\r\n\r\n"
            let headerData = header.data(using: .utf8)!
            connection.send(content: headerData + responseData, completion: .contentProcessed { _ in
                connection.cancel()
            })
        }.resume()
    }

    private func rewriteM3U8(_ content: String, baseURL: URL) -> String {
        content.components(separatedBy: "\n").map { line in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.hasPrefix("#") && !trimmed.isEmpty else { return line }
            if let segURL = URL(string: trimmed, relativeTo: baseURL)?.absoluteURL {
                let encoded = segURL.absoluteString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                return "http://localhost:\(port)/seg?url=\(encoded)"
            }
            return line
        }.joined(separator: "\n")
    }

    private func sendError(connection: NWConnection, code: Int) {
        let response = "HTTP/1.1 \(code) Error\r\nContent-Length: 0\r\n\r\n"
        connection.send(content: response.data(using: .utf8), completion: .contentProcessed { _ in
            connection.cancel()
        })
    }
}
