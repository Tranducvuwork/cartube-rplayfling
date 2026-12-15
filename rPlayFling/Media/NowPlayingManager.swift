import MediaPlayer
import AVFoundation

@MainActor
class NowPlayingManager: ObservableObject {
    static let shared = NowPlayingManager()

    @Published var currentTitle: String = ""
    @Published var currentArtist: String = ""
    @Published var duration: Double = 0
    @Published var currentTime: Double = 0
    @Published var isPlaying: Bool = false

    private var timeObserver: Any?
    weak var player: AVPlayer? {
        didSet { observePlayer() }
    }

    private init() {
        setupRemoteControls()
    }

    func updateNowPlaying(title: String? = nil, artist: String? = nil, artwork: UIImage? = nil) {
        var info: [String: Any] = [:]
        info[MPMediaItemPropertyTitle] = title ?? currentTitle
        info[MPMediaItemPropertyArtist] = artist ?? currentArtist
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = currentTime
        info[MPMediaItemPropertyPlaybackDuration] = duration
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        if let artwork = artwork {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: artwork.size) { _ in artwork }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    func updateNowPlaying() {
        updateNowPlaying(title: nil, artist: nil)
    }

    private func setupRemoteControls() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in
            self?.player?.play()
            self?.isPlaying = true
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            self?.player?.pause()
            self?.isPlaying = false
            return .success
        }
        center.skipBackwardCommand.preferredIntervals = [15]
        center.skipBackwardCommand.addTarget { [weak self] event in
            guard let self = self, let player = self.player else { return .commandFailed }
            let interval = (event as? MPSkipIntervalCommandEvent)?.interval ?? 15
            let newTime = max(0, CMTimeGetSeconds(player.currentTime()) - interval)
            player.seek(to: CMTime(seconds: newTime, preferredTimescale: 600))
            return .success
        }
        center.skipForwardCommand.preferredIntervals = [15]
        center.skipForwardCommand.addTarget { [weak self] event in
            guard let self = self, let player = self.player else { return .commandFailed }
            let interval = (event as? MPSkipIntervalCommandEvent)?.interval ?? 15
            let newTime = CMTimeGetSeconds(player.currentTime()) + interval
            player.seek(to: CMTime(seconds: newTime, preferredTimescale: 600))
            return .success
        }
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let self = self,
                  let player = self.player,
                  let posEvent = event as? MPChangePlaybackPositionCommandEvent
            else { return .commandFailed }
            player.seek(to: CMTime(seconds: posEvent.positionTime, preferredTimescale: 600))
            return .success
        }
    }

    private func observePlayer() {
        guard let player = player else { return }
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.5, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            Task { @MainActor in
                self?.currentTime = CMTimeGetSeconds(time)
                if let duration = self?.player?.currentItem?.duration {
                    self?.duration = CMTimeGetSeconds(duration)
                }
                self?.updateNowPlaying()
            }
        }
    }
}
