import Foundation
import Combine

struct Download: Identifiable {
    let id = UUID()
    let url: URL
    var filename: String
    var progress: Double = 0
    var state: State = .waiting
    var localURL: URL?
    var totalBytes: Int64 = 0
    var receivedBytes: Int64 = 0
    var error: String?

    enum State: String {
        case waiting = "Waiting"
        case downloading = "Downloading"
        case paused = "Paused"
        case completed = "Completed"
        case failed = "Failed"
    }
}

@MainActor
class DownloadManager: NSObject, ObservableObject {
    static let shared = DownloadManager()

    @Published var downloads: [Download] = []
    private var tasks: [UUID: URLSessionDownloadTask] = [:]
    private var session: URLSession!

    private override init() {
        super.init()
        let config = URLSessionConfiguration.background(withIdentifier: "com.vmlite.rplayfling.downloads")
        config.isDiscretionary = false
        config.sessionSendsLaunchEvents = true
        session = URLSession(configuration: config, delegate: self, delegateQueue: .main)
    }

    func startDownload(url: URL, filename: String? = nil) {
        let name = filename ?? url.lastPathComponent
        var download = Download(url: url, filename: name)
        downloads.append(download)

        let task = session.downloadTask(with: url)
        tasks[download.id] = task
        download.state = .downloading
        if let idx = downloads.firstIndex(where: { $0.id == download.id }) {
            downloads[idx] = download
        }
        task.resume()
    }

    func pause(download: Download) {
        tasks[download.id]?.cancel(byProducingResumeData: { [weak self] resumeData in
            Task { @MainActor in
                guard let self = self else { return }
                if let idx = self.downloads.firstIndex(where: { $0.id == download.id }) {
                    self.downloads[idx].state = .paused
                }
            }
        })
    }

    func cancel(download: Download) {
        tasks[download.id]?.cancel()
        tasks.removeValue(forKey: download.id)
        downloads.removeAll { $0.id == download.id }
    }

    func clearCompleted() {
        downloads.removeAll { $0.state == .completed }
    }
}

extension DownloadManager: URLSessionDownloadDelegate {
    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didFinishDownloadingTo location: URL
    ) {
        guard let id = tasks.first(where: { $0.value == downloadTask })?.key,
              let idx = downloads.firstIndex(where: { $0.id == id })
        else { return }

        let destDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Downloads")
        try? FileManager.default.createDirectory(at: destDir, withIntermediateDirectories: true)
        let dest = destDir.appendingPathComponent(downloads[idx].filename)
        try? FileManager.default.moveItem(at: location, to: dest)
        downloads[idx].state = .completed
        downloads[idx].localURL = dest
        downloads[idx].progress = 1.0
    }

    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64,
        totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        guard let id = tasks.first(where: { $0.value == downloadTask })?.key,
              let idx = downloads.firstIndex(where: { $0.id == id })
        else { return }
        downloads[idx].receivedBytes = totalBytesWritten
        downloads[idx].totalBytes = totalBytesExpectedToWrite
        downloads[idx].progress = totalBytesExpectedToWrite > 0
            ? Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
            : 0
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error = error,
              let downloadTask = task as? URLSessionDownloadTask,
              let id = tasks.first(where: { $0.value == downloadTask })?.key,
              let idx = downloads.firstIndex(where: { $0.id == id })
        else { return }
        downloads[idx].state = .failed
        downloads[idx].error = error.localizedDescription
    }
}
