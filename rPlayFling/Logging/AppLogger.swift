import Foundation
import os

class AppLogger {
    static let shared = AppLogger()

    private let logger = Logger(subsystem: "com.vmlite.rplayfling", category: "app")
    private var logFile: LogFile
    private let queue = DispatchQueue(label: "com.vmlite.rplayfling.logger", qos: .background)
    private var buffer: [String] = []

    private init() {
        logFile = LogFile()
    }

    func log(_ message: String, level: LogLevel = .info, file: String = #file, line: Int = #line) {
        let entry = "[\(level.rawValue)] [\(URL(fileURLWithPath: file).lastPathComponent):\(line)] \(message)"
        queue.async { [weak self] in
            self?.buffer.append(entry)
            if (self?.buffer.count ?? 0) > 500 {
                self?.buffer.removeFirst()
            }
            self?.logFile.write(entry)
        }
        switch level {
        case .info: logger.info("\(message)")
        case .debug: logger.debug("\(message)")
        case .warning: logger.warning("\(message)")
        case .error: logger.error("\(message)")
        }
    }

    func recentLogs() -> [String] {
        queue.sync { Array(buffer.suffix(100)) }
    }

    enum LogLevel: String {
        case debug = "DEBUG"
        case info = "INFO"
        case warning = "WARN"
        case error = "ERROR"
    }
}
