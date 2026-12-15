import SwiftUI
import WebKit

struct BrowserTopBarView: View {
    @ObservedObject var tabManager = BrowserTabManager.shared
    @State private var addressText: String = ""
    @State private var isEditing = false
    @FocusState private var fieldFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            backButton
            forwardButton
            addressBar
            reloadButton
            castButton
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(Color(.systemBackground))
    }

    private var backButton: some View {
        Button(action: { tabManager.goBack() }) {
            Image(systemName: "chevron.left")
                .imageScale(.medium)
        }
        .disabled(!(tabManager.activeTab?.canGoBack ?? false))
    }

    private var forwardButton: some View {
        Button(action: { tabManager.goForward() }) {
            Image(systemName: "chevron.right")
                .imageScale(.medium)
        }
        .disabled(!(tabManager.activeTab?.canGoForward ?? false))
    }

    private var addressBar: some View {
        HStack {
            if !isEditing {
                Image(systemName: "lock.fill")
                    .foregroundColor(.green)
                    .imageScale(.small)
            }
            TextField("Search or enter URL", text: $addressText)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .keyboardType(.webSearch)
                .focused($fieldFocused)
                .onSubmit {
                    tabManager.navigate(to: addressText)
                    isEditing = false
                    fieldFocused = false
                }
                .onAppear {
                    addressText = tabManager.activeTab?.url?.absoluteString ?? ""
                }
                .onChange(of: tabManager.activeTabIndex) { _ in
                    addressText = tabManager.activeTab?.url?.absoluteString ?? ""
                }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .onTapGesture {
            isEditing = true
            fieldFocused = true
            addressText = tabManager.activeTab?.url?.absoluteString ?? ""
        }
    }

    private var reloadButton: some View {
        Button(action: {
            if tabManager.activeTab?.isLoading == true {
                tabManager.stopLoading()
            } else {
                tabManager.reload()
            }
        }) {
            Image(systemName: tabManager.activeTab?.isLoading == true ? "xmark" : "arrow.clockwise")
                .imageScale(.medium)
        }
    }

    private var castButton: some View {
        Button(action: {
            // Open cast sheet
        }) {
            Image(systemName: "play.tv")
                .imageScale(.medium)
        }
    }
}
