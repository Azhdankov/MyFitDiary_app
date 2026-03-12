import SwiftUI

struct AddTemplateView: View {
    @Environment(\.dismiss) private var dismiss

    let studentId: String?
    let onSave: () -> Void

    init(studentId: String? = nil, onSave: @escaping () -> Void) {
        self.studentId = studentId
        self.onSave = onSave
    }

    @State private var name = ""
    @State private var description = ""
    @State private var exercises: [TemplateExerciseInput] = []
    @State private var availableExercises: [ExerciseModel] = []
    @State private var showExercisePicker = false
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showError = false

    private let network = NetworkService.shared

    var body: some View {
        NavigationStack {
            Form {
                Section("Основное") {
                    TextField("Название шаблона", text: $name)
                    TextField("Описание (необязательно)", text: $description, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Упражнения") {
                    ForEach(Array(exercises.enumerated()), id: \.offset) { index, exercise in
                        let exerciseModel = availableExercises.first { $0.id == exercise.exerciseId }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(exerciseModel?.name ?? "Упражнение")
                                .font(.subheadline.bold())

                            HStack(spacing: 12) {
                                ExerciseFieldView(label: "Подх.", value: Binding(
                                    get: { exercises[index].sets ?? 3 },
                                    set: { updateAt(index, sets: $0) }
                                ))

                                ExerciseFieldView(label: "Повт.", value: Binding(
                                    get: { exercises[index].reps ?? 10 },
                                    set: { updateAt(index, reps: $0) }
                                ))

                                WeightFieldView(label: "Вес", value: Binding(
                                    get: { exercises[index].weight ?? 0 },
                                    set: { updateAt(index, weight: $0 > 0 ? $0 : nil) }
                                ))

                                ExerciseFieldView(label: "Время(с)", value: Binding(
                                    get: { exercises[index].duration ?? 0 },
                                    set: { updateAt(index, duration: $0 > 0 ? $0 : nil) }
                                ))
                            }
                        }
                    }
                    .onDelete { indexSet in
                        exercises.remove(atOffsets: indexSet)
                        reindex()
                    }
                    .onMove { from, to in
                        exercises.move(fromOffsets: from, toOffset: to)
                        reindex()
                    }

                    Button(action: { showExercisePicker = true }) {
                        Label("Добавить упражнение", systemImage: "plus.circle")
                    }
                }
            }
            .navigationTitle("Новый шаблон")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Сохранить") {
                        Task { await save() }
                    }
                    .disabled(name.isEmpty || exercises.isEmpty || isSaving)
                }
            }
            .sheet(isPresented: $showExercisePicker) {
                ExercisePickerView(studentId: studentId) { selectedExercises in
                    for selected in selectedExercises {
                        if !availableExercises.contains(where: { $0.id == selected.id }) {
                            availableExercises.append(selected)
                        }
                        let input = TemplateExerciseInput(
                            exerciseId: selected.id,
                            order: exercises.count,
                            sets: 3,
                            reps: 10,
                            weight: nil,
                            warmupWeight: nil,
                            duration: nil
                        )
                        exercises.append(input)
                    }
                    reindex()
                }
            }
            .task {
                do {
                    let endpoint = studentId.map { "/trainer/students/\($0)/exercises" } ?? "/exercises"
                    availableExercises = try await network.request(endpoint)
                } catch {}
            }
            .alert("Ошибка", isPresented: $showError) {
                Button("OK") { showError = false }
            } message: {
                Text(errorMessage ?? "Неизвестная ошибка")
            }
        }
    }

    private func updateAt(_ index: Int, sets: Int? = nil, reps: Int? = nil, weight: Double?? = nil, duration: Int?? = nil) {
        let current = exercises[index]
        exercises[index] = TemplateExerciseInput(
            exerciseId: current.exerciseId,
            order: current.order,
            sets: sets ?? current.sets,
            reps: reps ?? current.reps,
            weight: weight ?? current.weight,
            warmupWeight: current.warmupWeight,
            duration: duration ?? current.duration
        )
    }

    private func reindex() {
        exercises = exercises.enumerated().map { index, ex in
            TemplateExerciseInput(
                exerciseId: ex.exerciseId,
                order: index,
                sets: ex.sets,
                reps: ex.reps,
                weight: ex.weight,
                warmupWeight: ex.warmupWeight,
                duration: ex.duration
            )
        }
    }

    private func save() async {
        isSaving = true
        defer { isSaving = false }

        let body = CreateTemplateRequest(
            name: name,
            description: description,
            exercises: exercises
        )

        do {
            let endpoint = studentId.map { "/trainer/students/\($0)/templates" } ?? "/templates"
            let _: WorkoutTemplateModel = try await network.request(endpoint, method: .POST, body: body)
            onSave()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
