import UIKit

class CarKeyboardView: UIView {
    var onTextEntered: ((String) -> Void)?
    private let textField = UITextField()
    private let doneButton = UIButton(type: .system)

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func setup() {
        backgroundColor = UIColor.systemBackground.withAlphaComponent(0.95)
        layer.cornerRadius = 12

        textField.placeholder = "Enter URL or search..."
        textField.borderStyle = .roundedRect
        textField.keyboardType = .webSearch
        textField.returnKeyType = .go
        textField.delegate = self
        textField.translatesAutoresizingMaskIntoConstraints = false
        addSubview(textField)

        doneButton.setTitle("Go", for: .normal)
        doneButton.addTarget(self, action: #selector(doneTapped), for: .touchUpInside)
        doneButton.translatesAutoresizingMaskIntoConstraints = false
        addSubview(doneButton)

        NSLayoutConstraint.activate([
            textField.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            textField.centerYAnchor.constraint(equalTo: centerYAnchor),
            textField.trailingAnchor.constraint(equalTo: doneButton.leadingAnchor, constant: -8),
            textField.heightAnchor.constraint(equalToConstant: 44),
            doneButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            doneButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            doneButton.widthAnchor.constraint(equalToConstant: 60)
        ])
    }

    @objc private func doneTapped() {
        guard let text = textField.text, !text.isEmpty else { return }
        onTextEntered?(text)
        textField.text = ""
        isHidden = true
    }
}

extension CarKeyboardView: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        doneTapped()
        return true
    }
}
