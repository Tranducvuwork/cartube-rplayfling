import Foundation
import Combine

struct Channel: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var url: String
    var group: String
    var logoURL: String?
    var epgID: String?

    init(id: UUID = UUID(), name: String, url: String, group: String = "General", logoURL: String? = nil) {
        self.id = id
        self.name = name
        self.url = url
        self.group = group
        self.logoURL = logoURL
    }
}

@MainActor
class ChannelStore: ObservableObject {
    static let shared = ChannelStore()

    @Published var channels: [Channel] = []
    @Published var groups: [String] = []
    @Published var isLoading = false

    private let key = "rPlayFling.channels"

    private init() {
        load()
    }

    func add(channel: Channel) {
        channels.append(channel)
        updateGroups()
        save()
    }

    func remove(_ channel: Channel) {
        channels.removeAll { $0.id == channel.id }
        updateGroups()
        save()
    }

    func channels(for group: String) -> [Channel] {
        channels.filter { $0.group == group }
    }

    func importM3U(from url: URL) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let content = String(data: data, encoding: .utf8) ?? ""
            let parsed = parseM3U(content)
            channels = parsed
            updateGroups()
            save()
        } catch {
            AppLogger.shared.log("M3U import error: \(error)")
        }
    }

    func importM3U(text: String) {
        let parsed = parseM3U(text)
        channels.append(contentsOf: parsed)
        updateGroups()
        save()
    }

    private func parseM3U(_ content: String) -> [Channel] {
        var result: [Channel] = []
        let lines = content.components(separatedBy: "\n")
        var i = 0
        while i < lines.count {
            let line = lines[i].trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("#EXTINF:") {
                var name = "Channel"
                var group = "General"
                var logo: String?

                // Parse #EXTINF attributes
                if let nameRange = line.range(of: ",") {
                    name = String(line[nameRange.upperBound...]).trimmingCharacters(in: .whitespaces)
                }
                if let groupMatch = line.range(of: #"group-title="([^"]+)""#, options: .regularExpression) {
                    let matched = String(line[groupMatch])
                    if let valueRange = matched.range(of: "\"", options: .backwards) {
                        let after = matched[matched.index(after: valueRange.lowerBound)...]
                        if let endRange = after.range(of: "\"") {
                            group = String(after[after.startIndex..<endRange.lowerBound])
                        }
                    }
                }
                if let logoMatch = line.range(of: #"tvg-logo="([^"]+)""#, options: .regularExpression) {
                    let matched = String(line[logoMatch])
                    let parts = matched.components(separatedBy: "\"")
                    if parts.count >= 2 { logo = parts[1] }
                }

                i += 1
                while i < lines.count && lines[i].trimmingCharacters(in: .whitespaces).isEmpty {
                    i += 1
                }
                if i < lines.count {
                    let urlLine = lines[i].trimmingCharacters(in: .whitespaces)
                    if !urlLine.hasPrefix("#") && !urlLine.isEmpty {
                        result.append(Channel(name: name, url: urlLine, group: group, logoURL: logo))
                    }
                }
            }
            i += 1
        }
        return result
    }

    private func updateGroups() {
        var seen = Set<String>()
        groups = channels.compactMap { ch in
            seen.insert(ch.group).inserted ? ch.group : nil
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(channels) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([Channel].self, from: data)
        else { return }
        channels = decoded
        updateGroups()
    }
}
