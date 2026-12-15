import SwiftUI

struct BrowserBottomToolbarView: View {
    @ObservedObject var tabManager = BrowserTabManager.shared
    @State private var showTabs = false
    @State private var showBookmarks = false
    @State private var showDownloads = false

    var body: some View {
        HStack {
            Spacer()
            Button(action: { showBookmarks = true }) {
                Image(systemName: "bookmark")
            }
            Spacer()
            Button(action: { showDownloads = true }) {
                Image(systemName: "arrow.down.circle")
            }
            Spacer()
            tabCountButton
            Spacer()
            Button(action: {}) {
                Image(systemName: "square.and.arrow.up")
            }
            Spacer()
        }
        .padding(.vertical, 8)
        .background(.thinMaterial)
        .sheet(isPresented: $showBookmarks) {
            FavoritesPageView()
        }
        .sheet(isPresented: $showDownloads) {
            DownloadsListView()
        }
        .sheet(isPresented: $showTabs) {
            tabSwitcherSheet
        }
    }

    private var tabCountButton: some View {
        Button(action: { showTabs = true }) {
            ZStack {
                RoundedRectangle(cornerRadius: 5)
                    .stroke(Color.primary, lineWidth: 1.5)
                    .frame(width: 24, height: 24)
                Text("\(tabManager.tabs.count)")
                    .font(.caption.bold())
            }
        }
    }

    private var tabSwitcherSheet: some View {
        NavigationView {
            List {
                ForEach(tabManager.tabs.indices, id: \.self) { idx in
                    let tab = tabManager.tabs[idx]
                    Button(action: {
                        tabManager.activateTab(at: idx)
                        showTabs = false
                    }) {
                        HStack {
                            Text(tab.title)
                            Spacer()
                            if idx == tabManager.activeTabIndex {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
                .onDelete { indexSet in
                    indexSet.forEach { tabManager.closeTab(at: $0) }
                }
            }
            .navigationTitle("Tabs")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("+ New Tab") {
                        tabManager.addNewTab()
                        showTabs = false
                    }
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") { showTabs = false }
                }
            }
        }
    }
}
