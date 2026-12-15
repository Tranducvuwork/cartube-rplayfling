import Foundation
import Combine

struct FavoriteItem: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var url: String
    var faviconData: Data?

    init(id: UUID = UUID(), title: String, url: String) {
        self.id = id
        self.title = title
        self.url = url
    }
}

@MainActor
class FavoritesStore: ObservableObject {
    static let shared = FavoritesStore()

    @Published var items: [FavoriteItem] = []

    private let key = "rPlayFling.favorites"

    private init() {
        load()
    }

    func add(title: String, url: String) {
        guard !items.contains(where: { $0.url == url }) else { return }
        items.append(FavoriteItem(title: title, url: url))
        save()
    }

    func remove(_ item: FavoriteItem) {
        items.removeAll { $0.id == item.id }
        save()
    }

    func remove(at offsets: IndexSet) {
        items.remove(atOffsets: offsets)
        save()
    }

    func move(from source: IndexSet, to destination: Int) {
        items.move(fromOffsets: source, toOffset: destination)
        save()
    }

    func contains(url: String) -> Bool {
        items.contains { $0.url == url }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([FavoriteItem].self, from: data)
        else { return }
        items = decoded
    }
}
