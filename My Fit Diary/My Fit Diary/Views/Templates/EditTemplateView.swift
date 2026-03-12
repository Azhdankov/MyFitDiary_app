import SwiftUI

struct EditTemplateView: View {
    @Environment(\.dismiss) private var dismiss

    let template: WorkoutTemplateModel
    let studentId: String?
    let onSave: () -> Void

    @State private var name: String
    @State private var description: String
    @State private var exercises: [TemplateExerciseInput]
    @State private var availableExercises: [ExerciseModel] = []
    @State private var showExercisePicker = false
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showError = false

    private let network = NetworkService.shared

    init(template: WorkoutTemplateModel, studentId: String? = nil, onSave: @escaping () -> Void) {
        self.template = template
        self.studentId = studentId
        self.onSave = onSave
        self._name = State(initialValue: template.name)
        self._description = State(initialValue: template.description)
        self._exercises = State(initialValue: template.exercises?.map { te in
            TemplateExerciseInput(
                exerciseId: te.exerciseId,
                order: te.order,
                sets: te.sets,
                reps: te.reps,
                weight: te.weight,
                warmupWeight: te.warmupWeight,
                duration: te.duration
            )
        } ?? [])
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Основное") {
                    TextField("Название", text: $name)
                    TextField("Описание", text: $description, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Упражнения") {
                    ForEach(exercises.indices, id: \.self) { index in
                        exerciseRow(at: index)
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
            .navigationTitle("Редактирование")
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
            .sheet(isPresented: $showExercisePicker) {
                ExercisePickerView { selectedExercises in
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
                    availableExercises = try await network.request("/exercises")
                } catch {}
            }
            .alert("Ошибка", isPresented: $showError) {
                Button("OK") { showError = false }
            } message: {
                Text(errorMessage ?? "Неизвестная ошибка")
            }
        }
    }

    @ViewBuilder
    private func exerciseRow(at index: Int) -> some View {
        let exercise = exercises[index]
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
                    get: { exercises[index].reps ?? 0 },
                    set: { updateAt(index, reps: .some($0 > 0 ? $0 : nil)) }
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

    private func updateAt(_ index: Int, sets: Int? = nil, reps: Int?? = nil, weight: Double?? = nil, duration: Int?? = nil) {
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

        let body = UpdateTemplateRequest(
            name: name,
            description: description,
            exercises: exercises
        )

        do {
            let endpoint: String
            if let studentId = studentId {
                endpoint = "/trainer/students/\(studentId)/templates/\(template.id)"
            } else {
                endpoint = "/templates/\(template.id)"
            }
            let _: WorkoutTemplateModel = try await network.request(
                endpoint,
                method: .PATCH,
                body: body
            )
            onSave()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
