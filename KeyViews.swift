import UIKit

/// A single keyboard key. It reacts on touch-down (not touch-up) so typing feels instant.
final class KeyButton: UIButton {
    enum Kind { case character, function, accent }

    var kind: Kind { didSet { applyColors() } }
    var onPress: (() -> Void)?
    var onRelease: (() -> Void)?

    init(kind: Kind) {
        self.kind = kind
        super.init(frame: .zero)
        layer.cornerRadius = 5
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.3
        layer.shadowRadius = 0
        layer.shadowOffset = CGSize(width: 0, height: 1)
        titleLabel?.font = .systemFont(ofSize: kind == .character ? 22 : 16)
        applyColors()
        addTarget(self, action: #selector(handleDown), for: .touchDown)
        addTarget(self, action: #selector(handleUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var isHighlighted: Bool { didSet { applyColors() } }

    private func applyColors() {
        let background: UIColor
        let foreground: UIColor
        switch kind {
        case .character:
            background = isHighlighted ? Theme.keyPressed : Theme.key
            foreground = Theme.text
        case .function:
            background = isHighlighted ? Theme.functionPressed : Theme.function
            foreground = Theme.text
        case .accent:
            background = isHighlighted ? Theme.blue.withAlphaComponent(0.8) : Theme.blue
            foreground = .white
        }
        backgroundColor = background
        setTitleColor(foreground, for: .normal)
        tintColor = foreground
    }

    func setSymbol(_ name: String) {
        let config = UIImage.SymbolConfiguration(pointSize: 18, weight: .regular)
        setImage(UIImage(systemName: name, withConfiguration: config), for: .normal)
    }

    @objc private func handleDown() { onPress?() }
    @objc private func handleUp() { onRelease?() }
}

/// "‹ 3 ›" control used to set how many characters are typed before sending.
final class LimitStepper: UIView {
    private let label = UILabel()
    private let range: ClosedRange<Int>
    private(set) var value: Int
    var onChange: ((Int) -> Void)?

    init(range: ClosedRange<Int>, value: Int) {
        self.range = range
        self.value = min(max(value, range.lowerBound), range.upperBound)
        super.init(frame: .zero)

        let minus = arrowButton("chevron.left", #selector(decrease))
        let plus = arrowButton("chevron.right", #selector(increase))
        label.font = .monospacedDigitSystemFont(ofSize: 17, weight: .bold)
        label.textColor = Theme.text
        label.textAlignment = .center
        label.text = "\(self.value)"
        label.widthAnchor.constraint(equalToConstant: 30).isActive = true

        let stack = UIStackView(arrangedSubviews: [minus, label, plus])
        stack.axis = .horizontal
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func arrowButton(_ symbol: String, _ action: Selector) -> UIButton {
        let b = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 15, weight: .bold)
        b.setImage(UIImage(systemName: symbol, withConfiguration: config), for: .normal)
        b.tintColor = Theme.accent
        b.addTarget(self, action: action, for: .touchDown)
        b.widthAnchor.constraint(equalToConstant: 34).isActive = true
        b.heightAnchor.constraint(equalToConstant: 34).isActive = true
        return b
    }

    @objc private func decrease() { set(value - 1) }
    @objc private func increase() { set(value + 1) }

    private func set(_ v: Int) {
        let clamped = min(max(v, range.lowerBound), range.upperBound)
        guard clamped != value else { return }
        value = clamped
        label.text = "\(clamped)"
        onChange?(clamped)
    }
}

/// One option row: title, limit arrows and an on/off switch.
final class OptionCard: UIView {
    let toggle = UISwitch()
    let stepper: LimitStepper

    init(title: String, range: ClosedRange<Int>, value: Int, isOn: Bool) {
        stepper = LimitStepper(range: range, value: value)
        super.init(frame: .zero)
        backgroundColor = Theme.card
        layer.cornerRadius = 12

        let name = UILabel()
        name.text = title
        name.font = .systemFont(ofSize: 16, weight: .semibold)
        name.textColor = Theme.text
        name.setContentHuggingPriority(.defaultLow, for: .horizontal)

        toggle.isOn = isOn
        toggle.onTintColor = Theme.accent

        let row = UIStackView(arrangedSubviews: [name, stepper, toggle])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            row.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
