import UIKit

/// Fasterboard keyboard for iPhone.
///
/// Tap the "•••" button above the keys to open the menu with two options:
/// Auto Alpha and Auto Numbers. When an option is on, the keyboard presses Return for you as
/// soon as the chosen number of letters (or digits) has been typed.
final class KeyboardViewController: UIInputViewController {

    // MARK: - Settings (kept inside the keyboard)

    private enum Store {
        private static let defaults = UserDefaults.standard

        static var alphaOn: Bool {
            get { defaults.bool(forKey: "alphaOn") }
            set { defaults.set(newValue, forKey: "alphaOn") }
        }
        static var alphaLimit: Int {
            get { max(1, defaults.integer(forKey: "alphaLimit")) }
            set { defaults.set(newValue, forKey: "alphaLimit") }
        }
        static var numOn: Bool {
            get { defaults.bool(forKey: "numOn") }
            set { defaults.set(newValue, forKey: "numOn") }
        }
        static var numLimit: Int {
            get { max(1, defaults.integer(forKey: "numLimit")) }
            set { defaults.set(newValue, forKey: "numLimit") }
        }
    }

    // MARK: - State

    private enum Page { case letters, numbers, symbols }
    private struct RowItem {
        let view: UIView
        let weight: CGFloat
    }

    private var page: Page = .letters
    private var isShifted = false
    private var capsLock = false
    private var lastShiftTap = Date.distantPast
    private var alphaCount = 0
    private var numCount = 0
    private var lastTyped = Date.distantPast
    private var deleteTimer: Timer?
    private var panelOpen = false

    private var letterKeys: [(char: String, button: KeyButton)] = []
    private var shiftKey: KeyButton?
    private var returnKey: KeyButton?

    // MARK: - Views

    private let topBar = UIView()
    private let statusLabel = UILabel()
    private let menuButton = UIButton(type: .system)
    private let keysBox = UIView()
    private let rowsStack = UIStackView()
    private let panel = UIView()
    private var alphaCard: OptionCard!
    private var numCard: OptionCard!

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.board

        let height = view.heightAnchor.constraint(equalToConstant: 262)
        height.priority = UILayoutPriority(rawValue: 999)
        height.isActive = true

        buildTopBar()
        buildKeysBox()
        buildPanel()
        rebuildKeys()
        updateStatus()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        alphaCount = 0
        numCount = 0
        updateReturnTitle()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        updateReturnTitle()
        // The host cleared the field (for example after a message was sent): start counting again.
        if Date().timeIntervalSince(lastTyped) > 0.7,
           (textDocumentProxy.documentContextBeforeInput ?? "").isEmpty {
            alphaCount = 0
            numCount = 0
        }
    }

    // MARK: - Top bar and menu

    private func buildTopBar() {
        topBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(topBar)
        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 38)
        ])

        statusLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        statusLabel.textColor = Theme.secondary
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        topBar.addSubview(statusLabel)

        menuButton.tintColor = Theme.text
        menuButton.setImage(menuImage(open: false), for: .normal)
        menuButton.addTarget(self, action: #selector(toggleMenu), for: .touchUpInside)
        menuButton.translatesAutoresizingMaskIntoConstraints = false
        topBar.addSubview(menuButton)

        NSLayoutConstraint.activate([
            statusLabel.leadingAnchor.constraint(equalTo: topBar.leadingAnchor, constant: 14),
            statusLabel.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            menuButton.trailingAnchor.constraint(equalTo: topBar.trailingAnchor, constant: -6),
            menuButton.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            menuButton.widthAnchor.constraint(equalToConstant: 48),
            menuButton.heightAnchor.constraint(equalToConstant: 38)
        ])
    }

    private func menuImage(open: Bool) -> UIImage? {
        let config = UIImage.SymbolConfiguration(pointSize: 18, weight: .bold)
        return UIImage(systemName: open ? "xmark" : "ellipsis", withConfiguration: config)
    }

    @objc private func toggleMenu() {
        panelOpen.toggle()
        panel.isHidden = !panelOpen
        keysBox.isHidden = panelOpen
        menuButton.setImage(menuImage(open: panelOpen), for: .normal)
    }

    private func updateStatus() {
        var parts: [String] = []
        if Store.alphaOn { parts.append("ALPHA · \(Store.alphaLimit)") }
        if Store.numOn { parts.append("NUMBERS · \(Store.numLimit)") }
        statusLabel.text = parts.isEmpty ? "FASTERBOARD" : parts.joined(separator: "   ")
        statusLabel.textColor = parts.isEmpty ? Theme.secondary : Theme.accent
    }

    private func buildPanel() {
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.backgroundColor = Theme.board
        panel.isHidden = true
        view.addSubview(panel)
        NSLayoutConstraint.activate([
            panel.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            panel.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            panel.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            panel.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        alphaCard = OptionCard(title: "Auto Alpha", range: 1...26, value: Store.alphaLimit, isOn: Store.alphaOn)
        numCard = OptionCard(title: "Auto Numbers", range: 1...20, value: Store.numLimit, isOn: Store.numOn)

        alphaCard.toggle.addTarget(self, action: #selector(alphaToggled(_:)), for: .valueChanged)
        numCard.toggle.addTarget(self, action: #selector(numToggled(_:)), for: .valueChanged)
        alphaCard.stepper.onChange = { [weak self] value in
            Store.alphaLimit = value
            self?.alphaCount = 0
            self?.updateStatus()
        }
        numCard.stepper.onChange = { [weak self] value in
            Store.numLimit = value
            self?.numCount = 0
            self?.updateStatus()
        }

        let stack = UIStackView(arrangedSubviews: [alphaCard, makeBrandRow(), numCard])
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -14),
            stack.centerYAnchor.constraint(equalTo: panel.centerYAnchor),
            alphaCard.heightAnchor.constraint(equalToConstant: 54),
            numCard.heightAnchor.constraint(equalToConstant: 54)
        ])
    }

    /// "LIKE WHAT ?" between the two options, flanked by thin lines.
    private func makeBrandRow() -> UIView {
        let label = UILabel()
        label.attributedText = NSAttributedString(string: "LIKE WHAT ?", attributes: [
            .font: UIFont.systemFont(ofSize: 12, weight: .semibold),
            .kern: 5.0,
            .foregroundColor: Theme.accent
        ])
        label.setContentHuggingPriority(.required, for: .horizontal)

        func line() -> UIView {
            let v = UIView()
            v.backgroundColor = Theme.accent.withAlphaComponent(0.35)
            v.heightAnchor.constraint(equalToConstant: 1).isActive = true
            return v
        }
        let left = line()
        let right = line()
        let row = UIStackView(arrangedSubviews: [left, label, right])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        left.widthAnchor.constraint(equalTo: right.widthAnchor).isActive = true
        row.heightAnchor.constraint(equalToConstant: 22).isActive = true
        return row
    }

    @objc private func alphaToggled(_ sender: UISwitch) {
        Store.alphaOn = sender.isOn
        alphaCount = 0
        updateStatus()
    }

    @objc private func numToggled(_ sender: UISwitch) {
        Store.numOn = sender.isOn
        numCount = 0
        updateStatus()
    }

    // MARK: - Keys area

    private func buildKeysBox() {
        keysBox.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(keysBox)
        rowsStack.axis = .vertical
        rowsStack.spacing = 10
        rowsStack.distribution = .fillEqually
        rowsStack.translatesAutoresizingMaskIntoConstraints = false
        keysBox.addSubview(rowsStack)
        NSLayoutConstraint.activate([
            keysBox.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 2),
            keysBox.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 4),
            keysBox.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -4),
            keysBox.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -6),
            rowsStack.topAnchor.constraint(equalTo: keysBox.topAnchor),
            rowsStack.bottomAnchor.constraint(equalTo: keysBox.bottomAnchor),
            rowsStack.leadingAnchor.constraint(equalTo: keysBox.leadingAnchor),
            rowsStack.trailingAnchor.constraint(equalTo: keysBox.trailingAnchor)
        ])
    }

    private func rebuildKeys() {
        rowsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        letterKeys.removeAll()
        shiftKey = nil
        returnKey = nil

        switch page {
        case .letters:
            buildLetterRows()
        case .numbers:
            buildSymbolRows(["1234567890", "-/:;()$&@\""], toggleTitle: "#+=", target: .symbols)
        case .symbols:
            buildSymbolRows(["[]{}#%^*+=", "_\\|~<>€£¥•"], toggleTitle: "123", target: .numbers)
        }
        rowsStack.addArrangedSubview(makeBottomRow(pageTitle: page == .letters ? "123" : "ABC",
                                                   target: page == .letters ? .numbers : .letters))
        updateReturnTitle()
        refreshShiftUI()
    }

    private func buildLetterRows() {
        let top = "qwertyuiop".map { letterKey(String($0)) }
        let middle = "asdfghjkl".map { letterKey(String($0)) }
        let bottom = "zxcvbnm".map { letterKey(String($0)) }

        rowsStack.addArrangedSubview(makeRow(top.map { RowItem(view: $0, weight: 1) }))

        var middleItems: [RowItem] = [RowItem(view: UIView(), weight: 0.5)]
        middleItems += middle.map { RowItem(view: $0, weight: 1) }
        middleItems.append(RowItem(view: UIView(), weight: 0.5))
        rowsStack.addArrangedSubview(makeRow(middleItems))

        let shift = makeKey(kind: .function, symbol: "shift") { [weak self] in self?.shiftTapped() }
        shiftKey = shift
        var bottomItems: [RowItem] = [RowItem(view: shift, weight: 1.4)]
        bottomItems += bottom.map { RowItem(view: $0, weight: 1) }
        bottomItems.append(RowItem(view: makeDeleteKey(), weight: 1.4))
        rowsStack.addArrangedSubview(makeRow(bottomItems))
    }

    private func buildSymbolRows(_ lines: [String], toggleTitle: String, target: Page) {
        for line in lines {
            let keys = line.map { symbolKey(String($0)) }
            rowsStack.addArrangedSubview(makeRow(keys.map { RowItem(view: $0, weight: 1) }))
        }
        let toggle = makeKey(kind: .function, title: toggleTitle) { [weak self] in self?.switchPage(target) }
        var items: [RowItem] = [RowItem(view: toggle, weight: 1.5)]
        items += ".,?!'".map { RowItem(view: symbolKey(String($0)), weight: 1.2) }
        items.append(RowItem(view: makeDeleteKey(), weight: 1.5))
        rowsStack.addArrangedSubview(makeRow(items))
    }

    private func makeBottomRow(pageTitle: String, target: Page) -> UIStackView {
        var items: [RowItem] = []
        let pageKey = makeKey(kind: .function, title: pageTitle) { [weak self] in self?.switchPage(target) }
        items.append(RowItem(view: pageKey, weight: 1.3))

        if needsInputModeSwitchButton {
            let globe = makeKey(kind: .function, symbol: "globe") { }
            globe.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
            items.append(RowItem(view: globe, weight: 1.3))
        }

        let space = makeKey(kind: .character, title: "space") { [weak self] in
            self?.textDocumentProxy.insertText(" ")
        }
        space.titleLabel?.font = .systemFont(ofSize: 16)
        items.append(RowItem(view: space, weight: 5))

        let ret = makeKey(kind: .function, title: "return") { [weak self] in self?.returnTapped() }
        returnKey = ret
        items.append(RowItem(view: ret, weight: 2.2))
        return makeRow(items)
    }

    /// Lays out keys in a row. Widths are proportional to the given weights.
    private func makeRow(_ items: [RowItem]) -> UIStackView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 6
        stack.alignment = .fill
        stack.distribution = .fill
        guard let reference = items.first else { return stack }

        for item in items {
            item.view.setContentHuggingPriority(UILayoutPriority(rawValue: 1), for: .horizontal)
            item.view.setContentCompressionResistancePriority(UILayoutPriority(rawValue: 1), for: .horizontal)
            stack.addArrangedSubview(item.view)
        }
        for item in items.dropFirst() {
            item.view.widthAnchor.constraint(equalTo: reference.view.widthAnchor,
                                             multiplier: item.weight / reference.weight).isActive = true
        }
        return stack
    }

    private func makeKey(kind: KeyButton.Kind, title: String? = nil, symbol: String? = nil,
                         onPress: @escaping () -> Void) -> KeyButton {
        let key = KeyButton(kind: kind)
        if let title = title { key.setTitle(title, for: .normal) }
        if let symbol = symbol { key.setSymbol(symbol) }
        key.onPress = onPress
        return key
    }

    private func letterKey(_ c: String) -> KeyButton {
        let key = makeKey(kind: .character, title: c) { [weak self] in
            guard let self = self else { return }
            self.type((self.isShifted || self.capsLock) ? c.uppercased() : c)
        }
        letterKeys.append((char: c, button: key))
        return key
    }

    private func symbolKey(_ c: String) -> KeyButton {
        makeKey(kind: .character, title: c) { [weak self] in self?.type(c) }
    }

    private func makeDeleteKey() -> KeyButton {
        let key = makeKey(kind: .function, symbol: "delete.left") { [weak self] in self?.startDelete() }
        key.onRelease = { [weak self] in self?.stopDelete() }
        return key
    }

    // MARK: - Typing

    private func type(_ text: String) {
        textDocumentProxy.insertText(text)
        lastTyped = Date()
        guard let ch = text.first else { return }

        if ch.isLetter {
            if isShifted && !capsLock {
                isShifted = false
                refreshShiftUI()
            }
            if Store.alphaOn {
                alphaCount += 1
                if alphaCount >= Store.alphaLimit { autoSend() }
            }
        } else if ("0"..."9").contains(ch), Store.numOn {
            numCount += 1
            if numCount >= Store.numLimit { autoSend() }
        }
    }

    /// Presses Return right after the character that reached the limit. No timer, no delay.
    private func autoSend() {
        alphaCount = 0
        numCount = 0
        textDocumentProxy.insertText("\n")
    }

    private func returnTapped() {
        alphaCount = 0
        numCount = 0
        textDocumentProxy.insertText("\n")
    }

    private func deleteOnce() {
        if let last = textDocumentProxy.documentContextBeforeInput?.last {
            if last.isLetter {
                alphaCount = max(0, alphaCount - 1)
            } else if ("0"..."9").contains(last) {
                numCount = max(0, numCount - 1)
            }
        }
        textDocumentProxy.deleteBackward()
    }

    private func startDelete() {
        deleteOnce()
        stopDelete()
        deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] _ in
            self?.beginDeleteRepeat()
        }
    }

    private func beginDeleteRepeat() {
        deleteTimer?.invalidate()
        let timer = Timer(timeInterval: 0.07, repeats: true) { [weak self] _ in self?.deleteOnce() }
        RunLoop.main.add(timer, forMode: .common)
        deleteTimer = timer
    }

    private func stopDelete() {
        deleteTimer?.invalidate()
        deleteTimer = nil
    }

    // MARK: - Shift, pages, return key

    private func shiftTapped() {
        let now = Date()
        if capsLock {
            capsLock = false
            isShifted = false
        } else if isShifted && now.timeIntervalSince(lastShiftTap) < 0.35 {
            capsLock = true
        } else {
            isShifted.toggle()
        }
        lastShiftTap = now
        refreshShiftUI()
    }

    /// Updates letters and the shift key in place, so typing never waits for a rebuild.
    private func refreshShiftUI() {
        let upper = isShifted || capsLock
        for item in letterKeys {
            item.button.setTitle(upper ? item.char.uppercased() : item.char, for: .normal)
        }
        guard let shift = shiftKey else { return }
        shift.setSymbol(capsLock ? "capslock.fill" : (isShifted ? "shift.fill" : "shift"))
        shift.kind = upper ? .character : .function
    }

    private func switchPage(_ target: Page) {
        page = target
        rebuildKeys()
    }

    private func updateReturnTitle() {
        guard let key = returnKey else { return }
        let title: String
        var highlighted = true
        switch textDocumentProxy.returnKeyType ?? .default {
        case .send: title = "send"
        case .search: title = "search"
        case .go: title = "go"
        case .done: title = "done"
        case .next: title = "next"
        case .join: title = "join"
        case .route: title = "route"
        case .continue: title = "continue"
        default:
            title = "return"
            highlighted = false
        }
        key.setTitle(title, for: .normal)
        key.kind = highlighted ? .accent : .function
    }
}
