import Foundation

@MainActor
@Observable
class AuthManager {
    var isAuthenticated = false
    var currentUser: UserResponse?
    var accessToken: String?
    var refreshToken: String?
    var isLoading = false

    init() {
        loadTokens()
        isAuthenticated = accessToken != nil
    }

    // MARK: - Auth Methods

    func login(email: String, password: String) async throws {
        #if DEBUG
        debugPrint("[Auth] login attempt for email: \(email)")
        #endif
        let network = NetworkService.shared
        let body = LoginRequest(email: email, password: password)
        do {
            let loginData: LoginData = try await network.request(
                "/auth/login",
                method: .POST,
                body: body,
                requiresAuth: false
            )
            saveTokens(access: loginData.accessToken, refresh: loginData.refreshToken)
            currentUser = loginData.user
            isAuthenticated = true
            #if DEBUG
            debugPrint("[Auth] login success, user id: \(loginData.user.id)")
            #endif
        } catch {
            #if DEBUG
            debugPrint("[Auth] login failed: \(error.localizedDescription)")
            #endif
            throw error
        }
    }

    func register(
        email: String,
        nickname: String,
        firstName: String,
        lastName: String,
        password: String
    ) async throws {
        _ = NetworkService.shared
        let body = RegisterRequest(
            email: email,
            nickname: nickname,
            firstName: firstName,
            lastName: lastName,
            password: password
        )
        // Response: { data: { id, email, nickname, emailVerified } }
        // We don't need to store anything here, just confirm success
        let _: EmptyResponse = try await {
            let urlString = "\(Config.baseURL)/auth/register"
            guard let url = URL(string: urlString) else {
                throw NetworkError.serverError("Invalid URL")
            }
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(body)
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw NetworkError.serverError("Invalid response")
            }
            if httpResponse.statusCode == 409 {
                let errorBody = try? JSONDecoder().decode(ErrorResponse.self, from: data)
                throw NetworkError.conflict(errorBody?.message ?? "Пользователь уже существует")
            }
            if httpResponse.statusCode == 422 {
                let errorBody = try? JSONDecoder().decode(ErrorResponse.self, from: data)
                throw NetworkError.validationError(errorBody?.message ?? "Ошибка валидации")
            }
            guard httpResponse.statusCode == 200 || httpResponse.statusCode == 201 else {
                let errorBody = try? JSONDecoder().decode(ErrorResponse.self, from: data)
                throw NetworkError.serverError(errorBody?.message ?? "Ошибка регистрации")
            }
            return EmptyResponse()
        }()
    }

    func verifyEmail(email: String, code: String) async throws {
        let network = NetworkService.shared
        let body = VerifyEmailRequest(email: email, code: code)
        // Backend returns { data: { message: "Email verified successfully" } }
        try await network.requestVoid("/auth/verify-email", method: .POST, body: body, requiresAuth: false)
    }

    func resendVerification(email: String) async throws {
        let network = NetworkService.shared
        let body = ResendVerificationRequest(email: email)
        try await network.requestVoid("/auth/resend-verification", method: .POST, body: body, requiresAuth: false)
    }

    func refresh() async throws -> String {
        guard let currentRefreshToken = refreshToken else {
            throw NetworkError.unauthorized
        }

        let urlString = "\(Config.baseURL)/auth/refresh"
        guard let url = URL(string: urlString) else {
            throw NetworkError.serverError("Invalid URL")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body = RefreshRequest(refreshToken: currentRefreshToken)
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.serverError("Invalid response")
        }

        guard httpResponse.statusCode == 200 else {
            await logout()
            throw NetworkError.unauthorized
        }

        let wrapped = try JSONDecoder().decode(APIResponse<RefreshData>.self, from: data)
        accessToken = wrapped.data.accessToken
        UserDefaults.standard.set(wrapped.data.accessToken, forKey: Config.accessTokenKey)
        return wrapped.data.accessToken
    }

    func logout() async {
        if let token = refreshToken {
            let network = NetworkService.shared
            let body = ["refreshToken": token]
            try? await network.requestVoid("/auth/logout", method: .POST, body: body)
        }
        clearTokens()
        isAuthenticated = false
        currentUser = nil
    }

    func loadCurrentUser() async throws {
        let network = NetworkService.shared
        do {
            let user: UserResponse = try await network.request("/users/me", method: .GET)
            currentUser = user
        } catch NetworkError.notFound {
            await logout()
        }
        // NetworkService already handles 401 by auto-refreshing and then auto-logging out
    }

    func updateProfile(firstName: String, lastName: String, nickname: String) async throws {
        let network = NetworkService.shared
        let body = UpdateProfileRequest(firstName: firstName, lastName: lastName, nickname: nickname)
        let user: UserResponse = try await network.request("/users/me", method: .PATCH, body: body)
        currentUser = user
    }

    func updateRoles(roles: [RoleValue]) async throws {
        let network = NetworkService.shared
        let body = UpdateRolesRequest(roles: roles)
        // Backend returns { data: { roles: [...] } }, not full user — reload after
        let _: RolesData = try await network.request("/users/roles", method: .PATCH, body: body)
        try await loadCurrentUser()
    }

    // MARK: - Token Persistence

    private func saveTokens(access: String, refresh: String) {
        accessToken = access
        refreshToken = refresh
        UserDefaults.standard.set(access, forKey: Config.accessTokenKey)
        UserDefaults.standard.set(refresh, forKey: Config.refreshTokenKey)
    }

    private func loadTokens() {
        accessToken = UserDefaults.standard.string(forKey: Config.accessTokenKey)
        refreshToken = UserDefaults.standard.string(forKey: Config.refreshTokenKey)
    }

    private func clearTokens() {
        accessToken = nil
        refreshToken = nil
        UserDefaults.standard.removeObject(forKey: Config.accessTokenKey)
        UserDefaults.standard.removeObject(forKey: Config.refreshTokenKey)
    }
}
