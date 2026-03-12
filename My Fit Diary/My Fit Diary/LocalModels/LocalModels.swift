import Foundation
import SwiftData

// MARK: - Sync Status

enum SyncStatus: String, Codable {
    case synced
    case pending
    case failed
}

// MARK: - Local Exercise

@Model
final class LocalExercise {
    @Attribute(.unique) var remoteId: String
    var name: String
    var exerciseDescription: String
    var muscleGroup: String
    var createdById: String
    var syncStatus: String
    var lastSyncedAt: Date?

    init(remoteId: String, name: String, exerciseDescription: String = "",
         muscleGroup: String = "", createdById: String, syncStatus: SyncStatus = .synced) {
        self.remoteId = remoteId
        self.name = name
        self.exerciseDescription = exerciseDescription
        self.muscleGroup = muscleGroup
        self.createdById = createdById
        self.syncStatus = syncStatus.rawValue
        self.lastSyncedAt = Date()
    }

    var status: SyncStatus {
        get { SyncStatus(rawValue: syncStatus) ?? .synced }
        set { syncStatus = newValue.rawValue }
    }

    static func from(_ model: ExerciseModel) -> LocalExercise {
        LocalExercise(
            remoteId: model.id,
            name: model.name,
            exerciseDescription: model.description,
            muscleGroup: model.muscleGroup,
            createdById: model.createdById
        )
    }
}

// MARK: - Local Template

@Model
final class LocalTemplate {
    @Attribute(.unique) var remoteId: String
    var name: String
    var templateDescription: String
    var createdById: String
    var exercisesData: Data?
    var syncStatus: String
    var lastSyncedAt: Date?

    init(remoteId: String, name: String, templateDescription: String = "",
         createdById: String, syncStatus: SyncStatus = .synced) {
        self.remoteId = remoteId
        self.name = name
        self.templateDescription = templateDescription
        self.createdById = createdById
        self.syncStatus = syncStatus.rawValue
        self.lastSyncedAt = Date()
    }

    var status: SyncStatus {
        get { SyncStatus(rawValue: syncStatus) ?? .synced }
        set { syncStatus = newValue.rawValue }
    }

    var exercises: [LocalTemplateExercise] {
        get {
            guard let data = exercisesData else { return [] }
            return (try? JSONDecoder().decode([LocalTemplateExercise].self, from: data)) ?? []
        }
        set {
            exercisesData = try? JSONEncoder().encode(newValue)
        }
    }

    static func from(_ model: WorkoutTemplateModel) -> LocalTemplate {
        let local = LocalTemplate(
            remoteId: model.id,
            name: model.name,
            templateDescription: model.description,
            createdById: model.createdById
        )
        local.exercises = model.exercises?.map { te in
            LocalTemplateExercise(
                exerciseId: te.exerciseId,
                order: te.order,
                sets: te.sets,
                reps: te.reps,
                weight: te.weight,
                warmupWeight: te.warmupWeight
            )
        } ?? []
        return local
    }
}

struct LocalTemplateExercise: Codable {
    let exerciseId: String
    let order: Int
    let sets: Int?
    let reps: Int?
    let weight: Double?
    let warmupWeight: Double?
}

// MARK: - Local Workout

@Model
final class LocalWorkout {
    @Attribute(.unique) var remoteId: String
    var date: String
    var workoutStatus: String
    var userId: String
    var createdById: String
    var templateId: String?
    var version: Int
    var exercisesData: Data?
    var pendingChangesData: Data?
    var syncStatus: String
    var lastSyncedAt: Date?

    init(remoteId: String, date: String, workoutStatus: WorkoutStatus,
         userId: String, createdById: String, templateId: String? = nil,
         version: Int = 1, syncStatus: SyncStatus = .synced) {
        self.remoteId = remoteId
        self.date = date
        self.workoutStatus = workoutStatus.rawValue
        self.userId = userId
        self.createdById = createdById
        self.templateId = templateId
        self.version = version
        self.syncStatus = syncStatus.rawValue
        self.lastSyncedAt = Date()
    }

    var status: SyncStatus {
        get { SyncStatus(rawValue: syncStatus) ?? .synced }
        set { syncStatus = newValue.rawValue }
    }

    var currentWorkoutStatus: WorkoutStatus {
        get { WorkoutStatus(rawValue: workoutStatus) ?? .planned }
        set { workoutStatus = newValue.rawValue }
    }

    var exercises: [LocalWorkoutExercise] {
        get {
            guard let data = exercisesData else { return [] }
            return (try? JSONDecoder().decode([LocalWorkoutExercise].self, from: data)) ?? []
        }
        set {
            exercisesData = try? JSONEncoder().encode(newValue)
        }
    }

    var hasPendingChanges: Bool {
        pendingChangesData != nil
    }

    static func from(_ model: ScheduledWorkoutModel) -> LocalWorkout {
        let local = LocalWorkout(
            remoteId: model.id,
            date: model.date,
            workoutStatus: model.status,
            userId: model.userId,
            createdById: model.createdById,
            templateId: model.templateId,
            version: model.version
        )
        local.exercises = model.exercises?.map { we in
            LocalWorkoutExercise(
                exerciseId: we.exerciseId,
                order: we.order,
                sets: we.sets,
                reps: we.reps,
                weight: we.weight,
                warmupWeight: we.warmupWeight,
                actualSets: we.actualSets,
                actualReps: we.actualReps,
                actualWeight: we.actualWeight
            )
        } ?? []
        if let pendingChanges = model.pendingChanges {
            local.pendingChangesData = try? JSONEncoder().encode(pendingChanges)
        }
        return local
    }
}

struct LocalWorkoutExercise: Codable {
    let exerciseId: String
    let order: Int
    let sets: Int?
    let reps: Int?
    let weight: Double?
    let warmupWeight: Double?
    let actualSets: Int?
    let actualReps: Int?
    let actualWeight: Double?
}

// MARK: - Pending Operation Queue

@Model
final class PendingOperation {
    var operationType: String
    var endpoint: String
    var httpMethod: String
    var bodyData: Data?
    var createdAt: Date
    var retryCount: Int
    var lastError: String?

    init(operationType: String, endpoint: String, httpMethod: String,
         bodyData: Data? = nil) {
        self.operationType = operationType
        self.endpoint = endpoint
        self.httpMethod = httpMethod
        self.bodyData = bodyData
        self.createdAt = Date()
        self.retryCount = 0
    }
}
