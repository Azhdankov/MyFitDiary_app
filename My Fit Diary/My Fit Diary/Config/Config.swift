import Foundation

enum Config {
    static let baseURL = ProcessInfo.processInfo.environment["API_BASE_URL"] ?? "http://217.179.49.178:3000"
    static let accessTokenKey = "access_token"
    static let refreshTokenKey = "refresh_token"
    static let themeKey = "app_theme"
}
