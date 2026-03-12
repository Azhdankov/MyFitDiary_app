import Foundation

enum HTTPMethod: String {
    case GET, POST, PATCH, DELETE, PUT
}

enum NetworkError: LocalizedError {
    case unauthorized
    case forbidden
    case notFound
    case conflict(String)
    case validationError(String)
    case serverError(String)
    case maxRetriesExceeded
    case noInternet
    case decodingError(Error)
    case emailNotVerified

    var errorDescription: String? {
        switch self {
        case .unauthorized:
            return "Необходима авторизация"
        case .forbidden:
            return "Доступ запрещён"
        case .notFound:
            return "Ресурс не найден"
        case .conflict(let message):
            return message
        case .validationError(let message):
            return message
        case .serverError(let message):
            return message
        case .maxRetriesExceeded:
            return "Сервер недоступен. Попробуйте позже"
        case .noInternet:
            return "Нет подключения к интернету"
        case .decodingError(let error):
            return "Ошибка обработки данных: \(error.localizedDescription)"
        case .emailNotVerified:
            return "Email не подтверждён. Пожалуйста, проверьте ваш почтовый ящик."
        }
    }
}

@MainActor
class NetworkService {
    static let shared = NetworkService()
    weak var authManager: AuthManager?

    private let maxRetries = 3
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        session = URLSession(configuration: config)
    }

    func configure(authManager: AuthManager) {
        self.authManager = authManager
    }

    // Unwraps { "data": T } wrapper automatically
    func request<T: Decodable>(
        _ endpoint: String,
        method: HTTPMethod = .GET,
        body: Encodable? = nil,
        requiresAuth: Bool = true
    ) async throws -> T {
        var lastError: Error = NetworkError.maxRetriesExceeded

        for attempt in 0..<maxRetries {
            do {
                let result: T = try await performRequest(
                    endpoint,
                    method: method,
                    body: body,
                    requiresAuth: requiresAuth
                )
                return result
            } catch let error as NetworkError {
                switch error {
                case .unauthorized:
                    if requiresAuth, let auth = authManager {
                        do {
                            _ = try await auth.refresh()
                            let result: T = try await performRequest(
                                endpoint,
                                method: method,
                                body: body,
                                requiresAuth: requiresAuth
                            )
                            return result
                        } catch {
                            await auth.logout()
                            throw NetworkError.unauthorized
                        }
                    }
                    throw error
                case .forbidden, .notFound, .conflict, .validationError, .decodingError, .emailNotVerified:
                    throw error
                case .serverError, .maxRetriesExceeded, .noInternet:
                    lastError = error
                    if attempt < maxRetries - 1 {
                        let delay = UInt64(pow(2.0, Double(attempt))) * 1_000_000_000
                        try await Task.sleep(nanoseconds: delay)
                    }
                }
            } catch let error as URLError {
                if error.code == .notConnectedToInternet || error.code == .networkConnectionLost {
                    throw NetworkError.noInternet
                }
                lastError = error
                if attempt < maxRetries - 1 {
                    let delay = UInt64(pow(2.0, Double(attempt))) * 1_000_000_000
                    try await Task.sleep(nanoseconds: delay)
                }
            } catch {
                lastError = error
                if attempt < maxRetries - 1 {
                    let delay = UInt64(pow(2.0, Double(attempt))) * 1_000_000_000
                    try await Task.sleep(nanoseconds: delay)
                }
            }
        }

        _ = lastError
        throw NetworkError.maxRetriesExceeded
    }

    // For endpoints that return 204 or { data: { message } }
    func requestVoid(
        _ endpoint: String,
        method: HTTPMethod = .POST,
        body: Encodable? = nil,
        requiresAuth: Bool = true
    ) async throws {
        try await performRequestVoid(endpoint, method: method, body: body, requiresAuth: requiresAuth)
    }

    private func performRequestVoid(
        _ endpoint: String,
        method: HTTPMethod,
        body: Encodable?,
        requiresAuth: Bool
    ) async throws {
        let urlString = "\(Config.baseURL)\(endpoint)"
        guard let url = URL(string: urlString) else {
            throw NetworkError.serverError("Invalid URL: \(urlString)")
        }
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = method.rawValue
        if body != nil {
            urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        if requiresAuth, let token = authManager?.accessToken {
            urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body = body {
            urlRequest.httpBody = try JSONEncoder().encode(body)
        }
        let (data, response) = try await session.data(for: urlRequest)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.serverError("Invalid response")
        }
        switch httpResponse.statusCode {
        case 200...204:
            return
        case 401:
            if requiresAuth, let auth = authManager {
                _ = try await auth.refresh()
                try await performRequestVoid(endpoint, method: method, body: body, requiresAuth: requiresAuth)
                return
            }
            throw NetworkError.unauthorized
        case 403:
            throw NetworkError.forbidden
        case 404:
            throw NetworkError.notFound
        case 409:
            let errorBody = try? JSONDecoder().decode(ErrorResponse.self, from: data)
            throw NetworkError.conflict(errorBody?.message ?? "Конфликт данных")
        default:
            let errorBody = try? JSONDecoder().decode(ErrorResponse.self, from: data)
            throw NetworkError.serverError(errorBody?.message ?? "Ошибка сервера (\(httpResponse.statusCode))")
        }
    }

    private func performRequest<T: Decodable>(
        _ endpoint: String,
        method: HTTPMethod,
        body: Encodable?,
        requiresAuth: Bool
    ) async throws -> T {
        let urlString = "\(Config.baseURL)\(endpoint)"
        guard let url = URL(string: urlString) else {
            throw NetworkError.serverError("Invalid URL: \(urlString)")
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = method.rawValue
        if body != nil {
            urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        if requiresAuth, let token = authManager?.accessToken {
            urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        if let body = body {
            urlRequest.httpBody = try JSONEncoder().encode(body)
        }

        let (data, response) = try await session.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.serverError("Invalid response")
        }

        #if DEBUG
        let responsePreview = String(data: data, encoding: .utf8).map { body in
            body.count > 500 ? String(body.prefix(500)) + "…" : body
        } ?? "<non-UTF8>"
        debugPrint("[Network] \(method.rawValue) \(endpoint) → \(httpResponse.statusCode), body: \(responsePreview)")
        #endif

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        switch httpResponse.statusCode {
        case 200, 201:
            if T.self == EmptyResponse.self {
                return EmptyResponse() as! T
            }
            if T.self == MessageData.self {
                // Try to decode { data: { message } }
                if let wrapped = try? decoder.decode(APIResponse<MessageData>.self, from: data) {
                    return wrapped.data as! T
                }
                return MessageData(message: "OK") as! T
            }
            // Unwrap { "data": T } or decode T directly if backend returns unwrapped
            do {
                let wrapped = try decoder.decode(APIResponse<T>.self, from: data)
                return wrapped.data
            } catch let wrapError {
                do {
                    return try decoder.decode(T.self, from: data)
                } catch {
                    #if DEBUG
                    debugPrint("[Network] Decode failed. Wrapped error: \(wrapError). Direct error: \(error). Raw: \(responsePreview)")
                    #endif
                    throw NetworkError.decodingError(error)
                }
            }
        case 204:
            if T.self == EmptyResponse.self { return EmptyResponse() as! T }
            if T.self == MessageData.self { return MessageData(message: "OK") as! T }
            throw NetworkError.decodingError(
                NSError(domain: "", code: 204, userInfo: [NSLocalizedDescriptionKey: "No content"])
            )
        case 400:
            let errorBody = try? decoder.decode(ErrorResponse.self, from: data)
            throw NetworkError.validationError(errorBody?.message ?? "Неверный запрос")
        case 401:
            throw NetworkError.unauthorized
        case 403:
            if let errorBody = try? decoder.decode(ErrorResponse.self, from: data),
               errorBody.error == "EMAIL_NOT_VERIFIED" {
                throw NetworkError.emailNotVerified
            }
            throw NetworkError.forbidden
        case 404:
            throw NetworkError.notFound
        case 409:
            let errorBody = try? decoder.decode(ErrorResponse.self, from: data)
            throw NetworkError.conflict(errorBody?.message ?? "Конфликт данных")
        case 422:
            let errorBody = try? decoder.decode(ErrorResponse.self, from: data)
            throw NetworkError.validationError(errorBody?.message ?? "Ошибка валидации")
        default:
            let errorBody = try? decoder.decode(ErrorResponse.self, from: data)
            throw NetworkError.serverError(errorBody?.message ?? "Ошибка сервера (\(httpResponse.statusCode))")
        }
    }
}
