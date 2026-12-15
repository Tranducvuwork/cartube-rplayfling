import AVFoundation
import UIKit

class AirPlayManager: NSObject {
    private var player: AVPlayer?
    private var playerItem: AVPlayerItem?

    func cast(url: URL) {
        playerItem = AVPlayerItem(url: url)
        player = AVPlayer(playerItem: playerItem)
        player?.allowsExternalPlayback = true
        player?.usesExternalPlaybackWhileExternalScreenIsActive = true
        player?.play()
        AppLogger.shared.log("AirPlay cast started: \(url)")
    }

    func stop() {
        player?.pause()
        player = nil
        playerItem = nil
    }

    var isConnectedToAirPlay: Bool {
        return AVAudioSession.sharedInstance().currentRoute.outputs.contains { output in
            output.portType == .airPlay
        }
    }
}
