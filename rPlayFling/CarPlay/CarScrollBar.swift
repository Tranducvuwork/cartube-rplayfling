import UIKit

class CarScrollBar: UIView {
    private weak var scrollView: UIScrollView?
    private let thumbView = UIView()
    private var isDragging = false
    private var dragStartY: CGFloat = 0
    private var dragStartOffset: CGFloat = 0

    init(scrollView: UIScrollView) {
        self.scrollView = scrollView
        super.init(frame: .zero)
        setup()
        scrollView.addObserver(self, forKeyPath: "contentOffset", options: .new, context: nil)
        scrollView.addObserver(self, forKeyPath: "contentSize", options: .new, context: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    deinit {
        scrollView?.removeObserver(self, forKeyPath: "contentOffset")
        scrollView?.removeObserver(self, forKeyPath: "contentSize")
    }

    private func setup() {
        backgroundColor = UIColor.white.withAlphaComponent(0.1)
        layer.cornerRadius = 4

        thumbView.backgroundColor = UIColor.white.withAlphaComponent(0.5)
        thumbView.layer.cornerRadius = 4
        addSubview(thumbView)

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        addGestureRecognizer(pan)
    }

    override func observeValue(
        forKeyPath keyPath: String?,
        of object: Any?,
        change: [NSKeyValueChangeKey: Any]?,
        context: UnsafeMutableRawPointer?
    ) {
        updateThumb()
    }

    private func updateThumb() {
        guard let sv = scrollView else { return }
        let contentHeight = sv.contentSize.height
        let visibleHeight = sv.bounds.height
        guard contentHeight > visibleHeight else {
            thumbView.isHidden = true
            return
        }
        thumbView.isHidden = false
        let ratio = visibleHeight / contentHeight
        let thumbHeight = max(44, bounds.height * ratio)
        let maxOffset = contentHeight - visibleHeight
        let progress = sv.contentOffset.y / maxOffset
        let maxY = bounds.height - thumbHeight
        let thumbY = progress * maxY
        thumbView.frame = CGRect(x: 0, y: thumbY, width: bounds.width, height: thumbHeight)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateThumb()
    }

    @objc private func handlePan(_ gr: UIPanGestureRecognizer) {
        guard let sv = scrollView else { return }
        let location = gr.location(in: self)
        switch gr.state {
        case .began:
            isDragging = true
            dragStartY = location.y
            dragStartOffset = sv.contentOffset.y
        case .changed:
            let dy = location.y - dragStartY
            let contentHeight = sv.contentSize.height
            let visibleHeight = sv.bounds.height
            let maxOffset = contentHeight - visibleHeight
            let scale = maxOffset / (bounds.height - thumbView.frame.height)
            let newOffset = max(0, min(maxOffset, dragStartOffset + dy * scale))
            sv.contentOffset = CGPoint(x: 0, y: newOffset)
        case .ended, .cancelled:
            isDragging = false
        default:
            break
        }
    }
}
