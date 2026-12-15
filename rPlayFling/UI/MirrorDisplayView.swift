import SwiftUI
import AVFoundation

// View shown on external displays (AirPlay, Chromecast mirroring target)
struct MirrorDisplayView: View {
    @State private var isShowingContent = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if isShowingContent {
                activeContent
            } else {
                idleScreen
            }
        }
        .preferredColorScheme(.dark)
    }

    private var idleScreen: some View {
        VStack(spacing: 20) {
            Image(systemName: "tv")
                .font(.system(size: 80))
                .foregroundColor(.white.opacity(0.3))
            Text("CarTube")
                .font(.largeTitle.bold())
                .foregroundColor(.white.opacity(0.5))
            Text("Ready to cast")
                .font(.title3)
                .foregroundColor(.white.opacity(0.3))
        }
    }

    private var activeContent: some View {
        // Placeholder for active cast content
        Text("Casting...")
            .foregroundColor(.white)
    }
}

class MirrorViewController: UIViewController {
    private var hostingController: UIHostingController<MirrorDisplayView>?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        let hc = UIHostingController(rootView: MirrorDisplayView())
        addChild(hc)
        hc.view.frame = view.bounds
        hc.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(hc.view)
        hc.didMove(toParent: self)
        hostingController = hc
    }
}
