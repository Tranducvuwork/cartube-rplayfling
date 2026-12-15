import SwiftUI

struct BrowserStartPageView: View {
    @ObservedObject private var favorites = FavoritesStore.shared
    @ObservedObject private var tabManager = BrowserTabManager.shared
    @State private var searchText = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                searchBar
                if !favorites.items.isEmpty {
                    favoritesSection
                }
                recentSection
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
    }

    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
            TextField("Search or enter URL", text: $searchText)
                .onSubmit {
                    tabManager.navigate(to: searchText)
                }
        }
        .padding(12)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var favoritesSection: some View {
        VStack(alignment: .leading) {
            Text("Favorites")
                .font(.headline)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 12) {
                ForEach(favorites.items) { item in
                    FavoriteTile(item: item)
                }
            }
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading) {
            Text("Quick Links")
                .font(.headline)
            ForEach(quickLinks, id: \.name) { link in
                Button(action: { tabManager.navigate(to: link.url) }) {
                    HStack {
                        Image(systemName: link.icon)
                            .frame(width: 32, height: 32)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        Text(link.name)
                        Spacer()
                    }
                    .padding(8)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private struct QuickLink {
        let name: String
        let url: String
        let icon: String
    }

    private var quickLinks: [QuickLink] = [
        QuickLink(name: "YouTube", url: "https://youtube.com", icon: "play.rectangle"),
        QuickLink(name: "Google", url: "https://google.com", icon: "magnifyingglass"),
        QuickLink(name: "Netflix", url: "https://netflix.com", icon: "film"),
    ]
}

struct FavoriteTile: View {
    let item: FavoriteItem
    @ObservedObject private var tabManager = BrowserTabManager.shared

    var body: some View {
        Button(action: { tabManager.navigate(to: item.url) }) {
            VStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(.secondarySystemBackground))
                    .frame(width: 50, height: 50)
                    .overlay {
                        Image(systemName: "globe")
                            .foregroundColor(.secondary)
                    }
                Text(item.title)
                    .font(.caption)
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
    }
}
