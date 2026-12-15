import SwiftUI

struct PlaylistDashboardView: View {
    @ObservedObject private var channelStore = ChannelStore.shared
    @State private var selectedGroup: String?
    @State private var searchText = ""
    @State private var showImport = false
    @State private var importURL = ""

    var filteredChannels: [Channel] {
        var result = channelStore.channels
        if let group = selectedGroup {
            result = result.filter { $0.group == group }
        }
        if !searchText.isEmpty {
            result = result.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
        return result
    }

    var body: some View {
        NavigationSplitView {
            groupList
        } detail: {
            channelList
        }
        .searchable(text: $searchText, prompt: "Search channels")
        .navigationTitle("Channels")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showImport = true }) {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showImport) {
            importSheet
        }
    }

    private var groupList: some View {
        List(selection: $selectedGroup) {
            Button(action: { selectedGroup = nil }) {
                Label("All Channels (\(channelStore.channels.count))", systemImage: "list.bullet")
            }
            ForEach(channelStore.groups, id: \.self) { group in
                Label(group, systemImage: "folder")
                    .tag(group)
            }
        }
        .navigationTitle("Groups")
    }

    private var channelList: some View {
        List(filteredChannels) { channel in
            Button(action: { playChannel(channel) }) {
                HStack {
                    Image(systemName: "play.tv")
                        .foregroundColor(.secondary)
                    VStack(alignment: .leading) {
                        Text(channel.name)
                        Text(channel.group)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Image(systemName: "play.fill")
                        .foregroundColor(.secondary)
                }
            }
            .swipeActions {
                Button(role: .destructive) {
                    channelStore.remove(channel)
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
        }
        .overlay {
            if filteredChannels.isEmpty {
                ContentUnavailableView("No Channels", systemImage: "tv.slash")
            }
        }
    }

    private var importSheet: some View {
        NavigationView {
            Form {
                Section("M3U Playlist URL") {
                    TextField("https://example.com/playlist.m3u", text: $importURL)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
                Section {
                    Button("Import") {
                        guard let url = URL(string: importURL) else { return }
                        Task { await channelStore.importM3U(from: url) }
                        showImport = false
                    }
                    .disabled(importURL.isEmpty)
                }
            }
            .navigationTitle("Import Playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { showImport = false }
                }
            }
        }
    }

    private func playChannel(_ channel: Channel) {
        guard let url = URL(string: channel.url) else { return }
        CastReceiverService.shared.castURL(url, title: channel.name)
    }
}
