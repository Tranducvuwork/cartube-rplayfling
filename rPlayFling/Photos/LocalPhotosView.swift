import SwiftUI
import Photos

struct LocalPhotosView: View {
    @StateObject private var vm = LocalPhotosViewModel()
    @State private var selectedAlbum: PHAssetCollection?
    @State private var showSlideshowSettings = false
    @State private var showingPermissionAlert = false

    var body: some View {
        NavigationView {
            Group {
                if vm.authorizationStatus == .notDetermined {
                    permissionRequestView
                } else if vm.authorizationStatus == .denied || vm.authorizationStatus == .restricted {
                    permissionDeniedView
                } else {
                    albumGrid
                }
            }
            .navigationTitle("Photos")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showSlideshowSettings = true }) {
                        Image(systemName: "gear")
                    }
                }
            }
        }
        .sheet(isPresented: $showSlideshowSettings) {
            SlideshowSettingsView()
        }
        .onAppear { vm.requestAccess() }
    }

    private var permissionRequestView: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            Text("Allow Access to Photos")
                .font(.headline)
            Text("CarTube shows photos from an album you choose as a slideshow on your car screen. Nothing is copied or uploaded.")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
            Button("Allow Access") {
                vm.requestAccess()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }

    private var permissionDeniedView: some View {
        ContentUnavailableView(
            "Photos Access Denied",
            systemImage: "photo.badge.exclamationmark",
            description: Text("Enable photo access in Settings to use slideshows.")
        )
    }

    private var albumGrid: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150))], spacing: 12) {
                ForEach(vm.albums, id: \.localIdentifier) { album in
                    AlbumTile(album: album) {
                        vm.selectAlbumForSlideshow(album)
                    }
                }
            }
            .padding()
        }
    }
}

struct AlbumTile: View {
    let album: PHAssetCollection
    let onSelect: () -> Void
    @State private var thumbnail: UIImage?

    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 4) {
                Group {
                    if let image = thumbnail {
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(1, contentMode: .fill)
                    } else {
                        Rectangle()
                            .fill(Color(.secondarySystemBackground))
                    }
                }
                .frame(height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                Text(album.localizedTitle ?? "Album")
                    .font(.caption)
                    .foregroundColor(.primary)
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
        .onAppear { loadThumbnail() }
    }

    private func loadThumbnail() {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.fetchLimit = 1
        let assets = PHAsset.fetchAssets(in: album, options: options)
        guard let asset = assets.firstObject else { return }
        PHImageManager.default().requestImage(
            for: asset,
            targetSize: CGSize(width: 300, height: 300),
            contentMode: .aspectFill,
            options: nil
        ) { image, _ in
            thumbnail = image
        }
    }
}

@MainActor
class LocalPhotosViewModel: ObservableObject {
    @Published var albums: [PHAssetCollection] = []
    @Published var authorizationStatus: PHAuthorizationStatus = .notDetermined

    func requestAccess() {
        PHPhotoLibrary.requestAuthorization(for: .readWrite) { [weak self] status in
            Task { @MainActor in
                self?.authorizationStatus = status
                if status == .authorized || status == .limited {
                    self?.loadAlbums()
                }
            }
        }
    }

    private func loadAlbums() {
        var collections: [PHAssetCollection] = []
        let smartAlbums = PHAssetCollection.fetchAssetCollections(with: .smartAlbum, subtype: .any, options: nil)
        smartAlbums.enumerateObjects { col, _, _ in collections.append(col) }
        let userAlbums = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: nil)
        userAlbums.enumerateObjects { col, _, _ in collections.append(col) }
        albums = collections
    }

    func selectAlbumForSlideshow(_ album: PHAssetCollection) {
        UserDefaults.standard.set(album.localIdentifier, forKey: "rPlayFling.slideshowAlbum")
        AppLogger.shared.log("Slideshow album selected: \(album.localizedTitle ?? "")")
    }
}
