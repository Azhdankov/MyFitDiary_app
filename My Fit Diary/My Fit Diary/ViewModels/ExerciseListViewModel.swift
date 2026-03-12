import Foundation

@MainActor
@Observable
class ExerciseListViewModel {
    var exercises: [ExerciseModel] = []
    var searchText = ""
    var isLoading = false
    var errorMessage: String?
    var showError = false

    private let network = NetworkService.shared

    var filteredExercises: [ExerciseModel] {
        if searchText.isEmpty {
            return exercises
        }
        return exercises.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.muscleGroup.localizedCaseInsensitiveContains(searchText)
        }
    }

    func loadExercises(studentId: String? = nil) async {
        isLoading = true
        defer { isLoading = false }

        do {
            let endpoint = studentId.map { "/trainer/students/\($0)/exercises" } ?? "/exercises"
            let result: [ExerciseModel] = try await network.request(endpoint)
            exercises = result
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func createExercise(name: String, description: String = "", muscleGroup: String = "") async throws {
        let body = CreateExerciseRequest(name: name, description: description, muscleGroup: muscleGroup)
        let exercise: ExerciseModel = try await network.request("/exercises", method: .POST, body: body)
        exercises.append(exercise)
    }

    func updateExercise(id: String, name: String, description: String, muscleGroup: String) async {
        do {
            let body = UpdateExerciseRequest(name: name, description: description, muscleGroup: muscleGroup)
            let updated: ExerciseModel = try await network.request("/exercises/\(id)", method: .PATCH, body: body)
            if let index = exercises.firstIndex(where: { $0.id == id }) {
                exercises[index] = updated
            }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func deleteExercise(id: String) async {
        do {
            try await network.requestVoid("/exercises/\(id)", method: .DELETE)
            exercises.removeAll { $0.id == id }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
