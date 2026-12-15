import SwiftUI

struct FavoritesPageView: View {
    @ObservedObject private var favorites = FavoritesStore.shared
    @ObservedObject private var tabManager = BrowserTabManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var editMode: EditMode = .inactive
    @State private var searchText = ""

    var filtered: [FavoriteItem] {
        if searchText.isEmpty { return favorites.items }
        return favorites.items.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            $0.url.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationView {
            Group {
                if favorites.items.isEmpty {
                    ContentUnavailableView(
                        "No Favorites",
                        systemImage: "star",
                        description: Text("Add favorites from the browser toolbar")
                    )
                } else {
                    List {
                        ForEach(filtered) { item in
                            Button(action: {
                                tabManager.navigate(to: item.url)
                                dismiss()
                            }) {
                                HStack {
                                    Image(systemName: "globe")
                                        .foregroundColor(.secondary)
                                        .frame(width: 32, height: 32)
                                        .background(Color(.secondarySystemBackground))
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                    VStack(alignment: .leading) {
                                        Text(item.title)
                                            .foregroundColor(.primary)
                                        Text(item.url)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)
                                    }
                                }
                            }
                        }
                        .onDelete { favorites.remove(at: $0) }
                        .onMove { favorites.move(from: $0, to: $1) }
                    }
                    .searchable(text: $searchText, prompt: "Search Favorites")
                }
            }
            .navigationTitle("Favorites")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    EditButton()
                }
            }
            .environment(\.editMode, $editMode)
        }
    }
}
