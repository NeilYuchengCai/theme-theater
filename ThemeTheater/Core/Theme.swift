import SwiftUI

enum Theme {
    static let bg = Color(uiColor: UIColor(hex: "#0B0D12"))
    static let surface = Color(uiColor: UIColor(hex: "#151922"))
    static let surface2 = Color(uiColor: UIColor(hex: "#1E2430"))
    static let accent = Color(uiColor: UIColor(hex: "#4F8CFF"))
    static let accent2 = Color(uiColor: UIColor(hex: "#7C5CFF"))
    static let danger = Color(uiColor: UIColor(hex: "#FF5470"))
    static let success = Color(uiColor: UIColor(hex: "#3DDC97"))
    static let text = Color(uiColor: UIColor(hex: "#F2F5FA"))
    static let text2 = Color(uiColor: UIColor(hex: "#9AA6BD"))
}

extension UIColor {
    convenience init(hex: String) {
        let s = hex.trimmingCharacters(in: .alphanumerics.inverted)
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        let r = CGFloat((v >> 16) & 0xFF) / 255
        let g = CGFloat((v >> 8) & 0xFF) / 255
        let b = CGFloat(v & 0xFF) / 255
        self.init(red: r, green: g, blue: b, alpha: 1)
    }
}

struct PrimaryButton: ViewModifier {
    var disabled = false
    func body(content: Content) -> some View {
        content
            .font(.system(size: 17, weight: .semibold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(
                LinearGradient(colors: disabled ? [.gray, .gray] : [Theme.accent, Theme.accent2],
                               startPoint: .leading, endPoint: .trailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .opacity(disabled ? 0.5 : 1)
            .animation(.easeInOut, value: disabled)
    }
}

extension View {
    func primaryButton(disabled: Bool = false) -> some View { modifier(PrimaryButton(disabled: disabled)) }
    func cardBackground() -> some View {
        self.background(Theme.surface).clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
