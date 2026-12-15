import SwiftUI

struct DownloadsListView: View {
    @ObservedObject private var downloadManager = DownloadManager.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Group {
                if downloadManager.downloads.isEmpty {
                    ContentUnavailableView(
                        "No Downloads",
                        systemImage: "arrow.down.circle",
                        description: Text("Downloads from websites will appear here")
                    )
                } else {
                    List {
                        ForEach(downloadManager.downloads) { download in
                            DownloadRow(download: download)
                        }
                    }
                }
            }
            .navigationTitle("Downloads")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if downloadManager.downloads.contains(where: { $0.state == .completed }) {
                        Button("Clear") { downloadManager.clearCompleted() }
                    }
                }
            }
        }
    }
}

struct DownloadRow: View {
    let download: Download

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Image(systemName: stateIcon)
                    .foregroundColor(stateColor)
                Text(download.filename)
                    .lineLimit(1)
                Spacer()
                Text(sizeText)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            if download.state == .downloading {
                ProgressView(value: download.progress)
                    .tint(.blue)
                Text("\(Int(download.progress * 100))%")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            if let error = download.error {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
        .padding(.vertical, 4)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                DownloadManager.shared.cancel(download: download)
            } label: {
                Label("Cancel", systemImage: "xmark")
            }
        }
    }

    private var stateIcon: String {
        switch download.state {
        case .waiting: return "clock"
        case .downloading: return "arrow.down.circle.fill"
        case .paused: return "pause.circle.fill"
        case .completed: return "checkmark.circle.fill"
        case .failed: return "exclamationmark.circle.fill"
        }
    }

    private var stateColor: Color {
        switch download.state {
        case .waiting: return .secondary
        case .downloading: return .blue
        case .paused: return .orange
        case .completed: return .green
        case .failed: return .red
        }
    }

    private var sizeText: String {
        if download.totalBytes > 0 {
            return ByteCountFormatter.string(fromByteCount: download.totalBytes, countStyle: .file)
        }
        return ""
    }
}

struct DownloadsToolbarButton: View {
    @ObservedObject private var downloadManager = DownloadManager.shared
    @State private var showDownloads = false

    var body: some View {
        Button(action: { showDownloads = true }) {
            ZStack(alignment: .topTrailing) {
                Image(systemName: "arrow.down.circle")
                if activeCount > 0 {
                    Text("\(activeCount)")
                        .font(.caption2.bold())
                        .foregroundColor(.white)
                        .padding(3)
                        .background(Color.red)
                        .clipShape(Circle())
                        .offset(x: 6, y: -6)
                }
            }
        }
        .sheet(isPresented: $showDownloads) {
            DownloadsListView()
        }
    }

    private var activeCount: Int {
        downloadManager.downloads.filter { $0.state == .downloading }.count
    }
}
