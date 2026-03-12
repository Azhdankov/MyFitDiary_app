import SwiftUI

struct AddExerciseView: View {
    @Environment(\.dismiss) private var dismiss

    let exercise: ExerciseModel?
    let studentId: String?
    let onSave: () -> Void

    @State private var name: String
    @State private var description: String
    @State private var muscleGroup: String
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showError = false

    private let network = NetworkService.shared

    init(exercise: ExerciseModel? = nil, studentId: String? = nil, onSave: @escaping () -> Void) {
        self.exercise = exercise
        self.studentId = studentId
        self.onSave = onSave
        _name = State(initialValue: exercise?.name ?? "")
        _description = State(initialValue: exercise?.description ?? "")
        _muscleGroup = State(initialValue: exercise?.muscleGroup ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Основное") {
                    TextField("Название", text: $name)
                    TextField("Группа мышц", text: $muscleGroup)
                }

                Section("Описание") {
                    TextField("Описание (необязательно)", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle(exercise == nil ? "Новое упражнение" : "Изменить упражнение")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Сохранить") {
                        Task { await save() }
                    }
                    .disabled(name.isEmpty || isSaving)
                }
            }
            .alert("Ошибка", isPresented: $showError) {
                Button("OK") { showError = false }
            } message: {
                Text(errorMessage ?? "Неизвестная ошибка")
            }
        }
    }

    private func save() async {
        isSaving = true
        defer { isSaving = false }

        do {
            if let existing = exercise {
                let body = UpdateExerciseRequest(name: name, description: description, muscleGroup: muscleGroup)
                let _: ExerciseModel = try await network.request("/exercises/\(existing.id)", method: .PATCH, body: body)
            } else {
                let body = CreateExerciseRequest(name: name, description: description, muscleGroup: muscleGroup)
                let endpoint = studentId.map { "/trainer/students/\($0)/exercises" } ?? "/exercises"
                let _: ExerciseModel = try await network.request(endpoint, method: .POST, body: body)
            }
            onSave()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
