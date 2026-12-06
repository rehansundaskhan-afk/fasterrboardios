import UIKit

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: alpha)
    }

    /// A color that follows the system light / dark appearance.
    static func dynamic(light: UInt32, dark: UInt32) -> UIColor {
        UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) }
    }
}

/// Fasterboard palette. Every color adapts to light and dark mode.
enum Theme {
    static let board = UIColor.dynamic(light: 0xD2D5DB, dark: 0x1F1F21)
    static let key = UIColor.dynamic(light: 0xFFFFFF, dark: 0x6C6C70)
    static let keyPressed = UIColor.dynamic(light: 0xAEB3BC, dark: 0x48484B)
    static let function = UIColor.dynamic(light: 0xAEB3BC, dark: 0x48484B)
    static let functionPressed = UIColor.dynamic(light: 0xFFFFFF, dark: 0x6C6C70)
    static let card = UIColor.dynamic(light: 0xFFFFFF, dark: 0x2C2C2E)
    static let text = UIColor.label
    static let secondary = UIColor.secondaryLabel
    static let accent = UIColor(hex: 0x9B4DFF)
    static let blue = UIColor(hex: 0x007AFF)
}
