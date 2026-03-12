import Foundation

@MainActor
@Observable
class ThemeManager {
    var isDarkMode: Bool

    init() {
        isDarkMode = UserDefaults.standard.bool(forKey: Config.themeKey)
    }

    func toggle() {
        isDarkMode.toggle()
        UserDefaults.standard.set(isDarkMode, forKey: Config.themeKey)
    }
}
