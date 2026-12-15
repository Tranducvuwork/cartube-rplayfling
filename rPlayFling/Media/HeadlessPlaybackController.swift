import AVFoundation
import UIKit

// Controls playback without a visible UI (for audio-only or background playback)
class HeadlessPlaybackController: NSObject {
    private var player: AVPlayer?
    private var playerItem: AVPlayerItem?
    var onPlaybackStateChanged: ((Bool) -> Void)?
    var onError: ((Error) -> Void)?

    var isPlaying: Bool { player?.timeControlStatus == .playing }

    func load(url: URL) {
        stop()
        playerItem = AVPlayerItem(url: url)
        player = AVPlayer(playerItem: playerItem)
        player?.allowsExternalPlayback = true
        Task { @MainActor in NowPlayingManager.shared.player = player }
        observePlayerItem()
    }

    func play() {
        player?.play()
        onPlaybackStateChanged?(true)
    }

    func pause() {
        player?.pause()
        onPlaybackStateChanged?(false)
    }

    func stop() {
        player?.pause()
        player = nil
        playerItem = nil
    }

    func seek(to seconds: Double) {
        player?.seek(to: CMTime(seconds: seconds, preferredTimescale: 600))
    }

    var currentTime: Double {
        guard let player = player else { return 0 }
        return CMTimeGetSeconds(player.currentTime())
    }

    var duration: Double {
        guard let item = playerItem else { return 0 }
        return CMTimeGetSeconds(item.duration)
    }

    private func observePlayerItem() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(playerItemDidEnd),
            name: .AVPlayerItemDidPlayToEndTime,
            object: playerItem
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(playerItemFailed),
            name: .AVPlayerItemFailedToPlayToEndTime,
            object: playerItem
        )
    }

    @objc private func playerItemDidEnd() {
        onPlaybackStateChanged?(false)
    }

    @objc private func playerItemFailed(_ notification: Notification) {
        if let error = notification.userInfo?[AVPlayerItemFailedToPlayToEndTimeErrorKey] as? Error {
            onError?(error)
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        stop()
    }
}
