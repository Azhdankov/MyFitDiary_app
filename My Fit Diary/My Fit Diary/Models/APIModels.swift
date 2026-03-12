import Foundation

// MARK: - Generic API Response Wrapper

struct APIResponse<T: Decodable>: Decodable {
    let data: T
}

struct MessageData: Decodable {
    let message: String
}

struct EmptyResponse: Codable {}

struct ErrorResponse: Decodable {
    let error: String?
    let message: String
}

// MARK: - Auth Models

struct LoginRequest: Encodable {
    let email: String
    let password: String
}

struct RegisterRequest: Encodable {
    let email: String
    let nickname: String
    let firstName: String
    let lastName: String
    let password: String
}

struct VerifyEmailRequest: Encodable {
    let email: String
    let code: String
}

struct ResendVerificationRequest: Encodable {
    let email: String
}

struct RefreshRequest: Encodable {
    let refreshToken: String
}

struct LoginData: Decodable {
    let accessToken: String
    let refreshToken: String
    let user: UserResponse
}

struct RefreshData: Decodable {
    let accessToken: String
}

// MARK: - User Models

enum RoleValue: String, Codable, CaseIterable, Identifiable {
    case user = "USER"
    case trainer = "TRAINER"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .user: return "Спортсмен"
        case .trainer: return "Тренер"
        }
    }
}

// Simplified user returned in invite/search contexts
struct SearchUserResult: Decodable, Identifiable {
    let id: String
    let nickname: String
    let firstName: String
    let lastName: String
    let roles: [RoleValue]

    var displayName: String {
        let full = "\(firstName) \(lastName)".trimmingCharacters(in: .whitespaces)
        return full.isEmpty ? nickname : full
    }

    var initials: String {
        let f = firstName.prefix(1)
        let l = lastName.prefix(1)
        let result = "\(f)\(l)"
        return result.isEmpty ? String(nickname.prefix(2)).uppercased() : result.uppercased()
    }
}

struct RolesData: Decodable {
    let roles: [RoleValue]
}

struct UserResponse: Decodable, Identifiable {
    let id: String
    let email: String
    let nickname: String
    let firstName: String
    let lastName: String
    let emailVerified: Bool
    let roles: [RoleValue]  // backend returns ["USER", "TRAINER"] strings
    let createdAt: String

    func hasRole(_ role: RoleValue) -> Bool {
        roles.contains(role)
    }

    var displayName: String {
        let full = "\(firstName) \(lastName)".trimmingCharacters(in: .whitespaces)
        return full.isEmpty ? nickname : full
    }

    var initials: String {
        let f = firstName.prefix(1)
        let l = lastName.prefix(1)
        let result = "\(f)\(l)"
        return result.isEmpty ? String(nickname.prefix(2)).uppercased() : result.uppercased()
    }

    var roleValues: [RoleValue] {
        roles
    }
}

struct UpdateProfileRequest: Encodable {
    let firstName: String
    let lastName: String
    let nickname: String
}

struct UpdateRolesRequest: Encodable {
    let roles: [RoleValue]
}

// MARK: - Exercise Models

struct ExerciseModel: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let description: String
    let muscleGroup: String
    let createdById: String
    let createdAt: String
    let updatedAt: String

    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    static func == (lhs: ExerciseModel, rhs: ExerciseModel) -> Bool { lhs.id == rhs.id }
}

struct CreateExerciseRequest: Encodable {
    let name: String
    let description: String
    let muscleGroup: String
}

struct UpdateExerciseRequest: Encodable {
    let name: String?
    let description: String?
    let muscleGroup: String?
}

// MARK: - Workout Template Models

struct TemplateExerciseModel: Decodable, Identifiable {
    let id: String
    let templateId: String
    let exerciseId: String
    let order: Int
    let sets: Int?
    let reps: Int?
    let weight: Double?
    let warmupWeight: Double?
    let duration: Int?
    let exercise: ExerciseModel?
}

struct WorkoutTemplateModel: Decodable, Identifiable {
    let id: String
    let name: String
    let description: String
    let createdById: String
    let createdAt: String
    let updatedAt: String
    let exercises: [TemplateExerciseModel]?
}

struct TemplateExerciseInput: Encodable {
    let exerciseId: String
    let order: Int
    let sets: Int?
    let reps: Int?
    let weight: Double?
    let warmupWeight: Double?
    let duration: Int?
}

struct CreateTemplateRequest: Encodable {
    let name: String
    let description: String
    let exercises: [TemplateExerciseInput]
}

struct UpdateTemplateRequest: Encodable {
    let name: String?
    let description: String?
    let exercises: [TemplateExerciseInput]?
}

// MARK: - Scheduled Workout Models

enum WorkoutStatus: String, Codable, CaseIterable {
    case planned = "PLANNED"
    case inProgress = "IN_PROGRESS"
    case completed = "COMPLETED"
    case cancelled = "CANCELLED"

    var displayName: String {
        switch self {
        case .planned: return "Запланирована"
        case .inProgress: return "В процессе"
        case .completed: return "Завершена"
        case .cancelled: return "Отменена"
        }
    }

    var iconName: String {
        switch self {
        case .planned: return "calendar"
        case .inProgress: return "flame.fill"
        case .completed: return "checkmark.circle.fill"
        case .cancelled: return "xmark.circle.fill"
        }
    }
}

struct WorkoutExerciseModel: Decodable, Identifiable {
    let id: String
    let workoutId: String
    let exerciseId: String
    let order: Int
    let sets: Int?
    let reps: Int?
    let weight: Double?
    let warmupWeight: Double?
    let duration: Int?
    let actualSets: Int?
    let actualReps: Int?
    let actualWeight: Double?
    let actualDuration: Int?
    let exercise: ExerciseModel?
}

struct WorkoutAuthor: Decodable {
    let id: String
    let nickname: String
}

struct ScheduledWorkoutModel: Decodable, Identifiable {
    let id: String
    let userId: String
    let templateId: String?
    let date: String
    let status: WorkoutStatus
    let version: Int
    let pendingChanges: AnyCodable?
    let pendingChangedById: String?
    let createdById: String
    let createdAt: String
    let updatedAt: String
    let exercises: [WorkoutExerciseModel]?
    let template: WorkoutTemplateModel?
    let createdBy: WorkoutAuthor?
    let pendingChangedBy: WorkoutAuthor?
    let comments: [WorkoutCommentModel]?

    var hasPendingChanges: Bool {
        pendingChanges != nil && pendingChangedById != nil
    }
}

struct WorkoutExerciseInput: Encodable {
    let exerciseId: String
    let order: Int
    let sets: Int?
    let reps: Int?
    let weight: Double?
    let warmupWeight: Double?
    let duration: Int?
    let actualSets: Int?
    let actualReps: Int?
    let actualWeight: Double?
    let actualDuration: Int?
}

struct CreateWorkoutRequest: Encodable {
    let userId: String?
    let templateId: String?
    let date: String
    let exercises: [WorkoutExerciseInput]
}

struct UpdateWorkoutRequest: Encodable {
    let date: String?
    let status: WorkoutStatus?
    let exercises: [WorkoutExerciseInput]?
    let version: Int
}

// MARK: - Comment Models

struct WorkoutCommentModel: Decodable, Identifiable {
    let id: String
    let workoutId: String
    let authorId: String
    let content: String
    let createdAt: String
    let updatedAt: String
    let author: WorkoutAuthor?
}

struct CreateCommentRequest: Encodable {
    let content: String
}

// MARK: - Invite Models

enum InviteStatus: String, Codable {
    case pending = "PENDING"
    case accepted = "ACCEPTED"
    case rejected = "REJECTED"

    var displayName: String {
        switch self {
        case .pending: return "Ожидает"
        case .accepted: return "Принято"
        case .rejected: return "Отклонено"
        }
    }
}

struct InviteUser: Decodable {
    let id: String
    let nickname: String
    let firstName: String?
    let lastName: String?
}

struct InviteModel: Decodable, Identifiable {
    let id: String
    let fromId: String
    let toId: String
    let status: InviteStatus
    let createdAt: String
    let updatedAt: String
    let from: InviteUser?
    let to: InviteUser?
}

struct InvitesResponse: Decodable {
    let sent: [InviteModel]
    let received: [InviteModel]
}

struct CreateInviteRequest: Encodable {
    let toNickname: String
}

struct RespondInviteRequest: Encodable {
    let action: String // "accept" or "reject"
}

// MARK: - Trainer / Student Models

struct TrainerStudentModel: Decodable, Identifiable {
    let id: String
    let trainerId: String
    let studentId: String
    let status: String
    let createdAt: String
    let updatedAt: String
    let trainer: UserResponse?
    let student: UserResponse?
}

// MARK: - AnyCodable (for pendingChanges JSON field)

struct AnyCodable: Codable {
    let value: Any

    init(_ value: Any) { self.value = value }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let dict = try? container.decode([String: AnyCodable].self) {
            value = dict.mapValues { $0.value }
        } else if let arr = try? container.decode([AnyCodable].self) {
            value = arr.map { $0.value }
        } else if let str = try? container.decode(String.self) {
            value = str
        } else if let num = try? container.decode(Double.self) {
            value = num
        } else if let bool = try? container.decode(Bool.self) {
            value = bool
        } else {
            value = NSNull()
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch value {
        case let dict as [String: Any]:
            try container.encode(dict.mapValues { AnyCodable($0) })
        case let arr as [Any]:
            try container.encode(arr.map { AnyCodable($0) })
        case let str as String:
            try container.encode(str)
        case let num as Double:
            try container.encode(num)
        case let bool as Bool:
            try container.encode(bool)
        default:
            try container.encodeNil()
        }
    }
}
