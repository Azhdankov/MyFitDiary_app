import Foundation

@MainActor
@Observable
class TemplateListViewModel {
    var templates: [WorkoutTemplateModel] = []
    var isLoading = false
    var errorMessage: String?
    var showError = false

    private let network = NetworkService.shared

    func loadTemplates(studentId: String? = nil) async {
        isLoading = true
        defer { isLoading = false }

        do {
            let endpoint = studentId.map { "/trainer/students/\($0)/templates" } ?? "/templates"
            let result: [WorkoutTemplateModel] = try await network.request(endpoint)
            templates = result
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func createTemplate(name: String, description: String = "", exercises: [TemplateExerciseInput]) async throws {
        let body = CreateTemplateRequest(name: name, description: description, exercises: exercises)
        let template: WorkoutTemplateModel = try await network.request("/templates", method: .POST, body: body)
        templates.append(template)
    }

    func updateTemplate(id: String, name: String?, description: String?, exercises: [TemplateExerciseInput]?) async throws {
        let body = UpdateTemplateRequest(name: name, description: description, exercises: exercises)
        let template: WorkoutTemplateModel = try await network.request("/templates/\(id)", method: .PATCH, body: body)
        if let index = templates.firstIndex(where: { $0.id == id }) {
            templates[index] = template
        }
    }

    func deleteTemplate(id: String) async {
        do {
            try await network.requestVoid("/templates/\(id)", method: .DELETE)
            templates.removeAll { $0.id == id }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
