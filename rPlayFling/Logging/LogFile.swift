import Foundation

class LogFile {
    private let url: URL
    private var handle: FileHandle?
    private let maxSize: Int = 5 * 1024 * 1024 // 5 MB

    init() {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        url = dir.appendingPathComponent("rPlayFling.log")
        openFile()
    }

    func write(_ message: String) {
        guard let handle = handle else { return }
        let line = "\(ISO8601DateFormatter().string(from: Date())) \(message)\n"
        guard let data = line.data(using: .utf8) else { return }
        do {
            try handle.seekToEnd()
            handle.write(data)
            rotateIfNeeded()
        } catch {
            // ignore write errors
        }
    }

    func readAll() -> String {
        (try? String(contentsOf: url, encoding: .utf8)) ?? ""
    }

    private func openFile() {
        if !FileManager.default.fileExists(atPath: url.path) {
            FileManager.default.createFile(atPath: url.path, contents: nil)
        }
        handle = try? FileHandle(forWritingTo: url)
    }

    private func rotateIfNeeded() {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attrs[.size] as? Int, size > maxSize
        else { return }
        let archive = url.deletingLastPathComponent().appendingPathComponent("rPlayFling.old.log")
        try? FileManager.default.removeItem(at: archive)
        try? FileManager.default.copyItem(at: url, to: archive)
        try? "".write(to: url, atomically: true, encoding: .utf8)
        openFile()
    }

    deinit {
        try? handle?.close()
    }
}

struct ServerLogEntry: Codable {
    let timestamp: Date
    let level: String
    let message: String
}
