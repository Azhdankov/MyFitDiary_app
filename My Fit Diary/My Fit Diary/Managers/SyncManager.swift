import Foundation
import SwiftData

@MainActor
@Observable
class SyncManager {
    var isSyncing = false

    private let modelContext: ModelContext
    private let network = NetworkService.shared

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Exercise Sync

    func syncExercises(_ exercises: [ExerciseModel]) {
        for exercise in exercises {
            let remoteId = exercise.id
            let descriptor = FetchDescriptor<LocalExercise>(
                predicate: #Predicate { $0.remoteId == remoteId }
            )
            if let existing = try? modelContext.fetch(descriptor).first {
                existing.name = exercise.name
                existing.exerciseDescription = exercise.description
                existing.muscleGroup = exercise.muscleGroup
                existing.createdById = exercise.createdById
                existing.status = .synced
                existing.lastSyncedAt = Date()
            } else {
                modelContext.insert(LocalExercise.from(exercise))
            }
        }
        try? modelContext.save()
    }

    // MARK: - Template Sync

    func syncTemplates(_ templates: [WorkoutTemplateModel]) {
        for template in templates {
            let remoteId = template.id
            let descriptor = FetchDescriptor<LocalTemplate>(
                predicate: #Predicate { $0.remoteId == remoteId }
            )
            if let existing = try? modelContext.fetch(descriptor).first {
                existing.name = template.name
                existing.templateDescription = template.description
                existing.createdById = template.createdById
                existing.exercises = template.exercises?.map { te in
                    LocalTemplateExercise(
                        exerciseId: te.exerciseId,
                        order: te.order,
                        sets: te.sets,
                        reps: te.reps,
                        weight: te.weight,
                        warmupWeight: te.warmupWeight
                    )
                } ?? []
                existing.status = .synced
                existing.lastSyncedAt = Date()
            } else {
                modelContext.insert(LocalTemplate.from(template))
            }
        }
        try? modelContext.save()
    }

    // MARK: - Workout Sync

    func syncWorkouts(_ workouts: [ScheduledWorkoutModel]) {
        for workout in workouts {
            let remoteId = workout.id
            let descriptor = FetchDescriptor<LocalWorkout>(
                predicate: #Predicate { $0.remoteId == remoteId }
            )
            if let existing = try? modelContext.fetch(descriptor).first {
                existing.date = workout.date
                existing.currentWorkoutStatus = workout.status
                existing.version = workout.version
                existing.createdById = workout.createdById
                existing.templateId = workout.templateId
                existing.exercises = workout.exercises?.map { we in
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
                if let pendingChanges = workout.pendingChanges {
                    existing.pendingChangesData = try? JSONEncoder().encode(pendingChanges)
                } else {
                    existing.pendingChangesData = nil
                }
                existing.status = .synced
                existing.lastSyncedAt = Date()
            } else {
                modelContext.insert(LocalWorkout.from(workout))
            }
        }
        try? modelContext.save()
    }

    // MARK: - Pending Operations

    func queueOperation(type: String, endpoint: String, method: String, body: Encodable? = nil) {
        let bodyData: Data?
        if let body = body {
            bodyData = try? JSONEncoder().encode(AnyEncodable(body))
        } else {
            bodyData = nil
        }

        let op = PendingOperation(
            operationType: type,
            endpoint: endpoint,
            httpMethod: method,
            bodyData: bodyData
        )
        modelContext.insert(op)
        try? modelContext.save()
    }

    func retryPendingOperations() async {
        isSyncing = true
        defer { isSyncing = false }

        let descriptor = FetchDescriptor<PendingOperation>(
            sortBy: [SortDescriptor(\.createdAt)]
        )

        guard let operations = try? modelContext.fetch(descriptor) else { return }

        for operation in operations {
            do {
                let method = HTTPMethod(rawValue: operation.httpMethod) ?? .POST
                try await network.requestVoid(
                    operation.endpoint,
                    method: method,
                    body: operation.bodyData.map { RawBody(data: $0) }
                )
                modelContext.delete(operation)
            } catch {
                operation.retryCount += 1
                operation.lastError = error.localizedDescription
                if operation.retryCount >= 5 {
                    modelContext.delete(operation)
                }
            }
        }
        try? modelContext.save()
    }

    // MARK: - Local Data Access

    func getLocalExercises() -> [LocalExercise] {
        let descriptor = FetchDescriptor<LocalExercise>(
            sortBy: [SortDescriptor(\.name)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func getLocalWorkouts(for datePrefix: String) -> [LocalWorkout] {
        let descriptor = FetchDescriptor<LocalWorkout>(
            predicate: #Predicate { $0.date.starts(with: datePrefix) }
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }
}

// MARK: - Helpers

struct AnyEncodable: Encodable {
    private let encodeClosure: (Encoder) throws -> Void

    init(_ value: Encodable) {
        encodeClosure = { encoder in
            try value.encode(to: encoder)
        }
    }

    func encode(to encoder: Encoder) throws {
        try encodeClosure(encoder)
    }
}

struct RawBody: Encodable {
    let data: Data

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(data)
    }
}
