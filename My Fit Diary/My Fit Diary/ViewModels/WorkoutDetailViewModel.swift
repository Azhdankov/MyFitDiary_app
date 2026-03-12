import Foundation

@MainActor
@Observable
class WorkoutDetailViewModel {
    var workout: ScheduledWorkoutModel?
    var comments: [WorkoutCommentModel] = []
    var isLoading = false
    var errorMessage: String?
    var showError = false
    var newComment = ""
    var isSaving = false

    private let network = NetworkService.shared

    func loadWorkout(id: String) async {
        isLoading = true
        defer { isLoading = false }

        do {
            let result: ScheduledWorkoutModel = try await network.request("/workouts/\(id)")
            workout = result
            comments = result.comments ?? []
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func updateStatus(_ status: WorkoutStatus) async {
        guard let workout = workout else { return }
        isSaving = true
        defer { isSaving = false }

        let body = UpdateWorkoutRequest(
            date: nil,
            status: status,
            exercises: nil,
            version: workout.version
        )

        do {
            let updated: ScheduledWorkoutModel = try await network.request(
                "/workouts/\(workout.id)",
                method: .PATCH,
                body: body
            )
            self.workout = updated
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func addComment() async {
        guard !newComment.trimmingCharacters(in: .whitespaces).isEmpty,
              let workout = workout else { return }
        isSaving = true
        defer { isSaving = false }

        let body = CreateCommentRequest(content: newComment)

        do {
            let comment: WorkoutCommentModel = try await network.request(
                "/workouts/\(workout.id)/comments",
                method: .POST,
                body: body
            )
            comments.append(comment)
            newComment = ""
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func acceptPendingChanges() async {
        guard let workout = workout else { return }
        isSaving = true
        defer { isSaving = false }

        do {
            let updated: ScheduledWorkoutModel = try await network.request(
                "/workouts/\(workout.id)/accept-changes",
                method: .POST
            )
            self.workout = updated
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func rejectPendingChanges() async {
        guard let workout = workout else { return }
        isSaving = true
        defer { isSaving = false }

        do {
            let updated: ScheduledWorkoutModel = try await network.request(
                "/workouts/\(workout.id)/reject-changes",
                method: .POST
            )
            self.workout = updated
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
