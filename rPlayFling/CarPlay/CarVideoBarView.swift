import UIKit
import AVFoundation

class CarVideoBarView: UIView {
    var onPlayPause: (() -> Void)?
    var onSeekBack: (() -> Void)?
    var onSeekForward: (() -> Void)?
    var onCast: (() -> Void)?

    private let playPauseButton = UIButton(type: .system)
    private let seekBackButton = UIButton(type: .system)
    private let seekForwardButton = UIButton(type: .system)
    private let castButton = UIButton(type: .system)
    private let progressSlider = UISlider()
    private let timeLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func setup() {
        backgroundColor = UIColor.black.withAlphaComponent(0.8)

        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 12
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        seekBackButton.setImage(UIImage(systemName: "gobackward.15"), for: .normal)
        seekBackButton.tintColor = .white
        seekBackButton.addTarget(self, action: #selector(seekBackTapped), for: .touchUpInside)

        playPauseButton.setImage(UIImage(systemName: "play.fill"), for: .normal)
        playPauseButton.tintColor = .white
        playPauseButton.addTarget(self, action: #selector(playPauseTapped), for: .touchUpInside)

        seekForwardButton.setImage(UIImage(systemName: "goforward.15"), for: .normal)
        seekForwardButton.tintColor = .white
        seekForwardButton.addTarget(self, action: #selector(seekForwardTapped), for: .touchUpInside)

        castButton.setImage(UIImage(systemName: "play.tv"), for: .normal)
        castButton.tintColor = .white
        castButton.addTarget(self, action: #selector(castTapped), for: .touchUpInside)

        progressSlider.minimumTrackTintColor = .systemBlue
        progressSlider.maximumTrackTintColor = .systemGray

        timeLabel.textColor = .white
        timeLabel.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        timeLabel.text = "0:00"

        [seekBackButton, playPauseButton, seekForwardButton, progressSlider, timeLabel, castButton].forEach {
            stack.addArrangedSubview($0)
        }

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8)
        ])
    }

    func updatePlayState(isPlaying: Bool) {
        let imageName = isPlaying ? "pause.fill" : "play.fill"
        playPauseButton.setImage(UIImage(systemName: imageName), for: .normal)
    }

    func updateProgress(current: Double, total: Double) {
        progressSlider.value = total > 0 ? Float(current / total) : 0
        timeLabel.text = formatTime(current)
    }

    private func formatTime(_ seconds: Double) -> String {
        let h = Int(seconds) / 3600
        let m = (Int(seconds) % 3600) / 60
        let s = Int(seconds) % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%d:%02d", m, s)
    }

    @objc private func playPauseTapped() { onPlayPause?() }
    @objc private func seekBackTapped() { onSeekBack?() }
    @objc private func seekForwardTapped() { onSeekForward?() }
    @objc private func castTapped() { onCast?() }
}
