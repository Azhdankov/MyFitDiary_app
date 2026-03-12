import SwiftUI

struct EditWorkoutView: View {
    @Environment(\.dismiss) private var dismiss

    let workout: ScheduledWorkoutModel
    let onSave: () -> Void

    @State private var exercises: [WorkoutExerciseInput]
    @State private var availableExercises: [ExerciseModel] = []
    @State private var showExercisePicker = false
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showError = false

    private let network = NetworkService.shared

    init(workout: ScheduledWorkoutModel, onSave: @escaping () -> Void) {
        self.workout = workout
        self.onSave = onSave
        let prefill = workout.status == .inProgress || workout.status == .completed
        self._exercises = State(initialValue: workout.exercises?.map { ex in
            WorkoutExerciseInput(
                exerciseId: ex.exerciseId,
                order: ex.order,
                sets: ex.sets,
                reps: ex.reps,
                weight: ex.weight,
                warmupWeight: ex.warmupWeight,
                duration: ex.duration,
                actualSets: prefill ? (ex.actualSets.flatMap { $0 > 0 ? $0 : nil } ?? ex.sets) : ex.actualSets,
                actualReps: prefill ? (ex.actualReps.flatMap { $0 > 0 ? $0 : nil } ?? ex.reps) : ex.actualReps,
                actualWeight: prefill ? (ex.actualWeight.flatMap { $0 > 0 ? $0 : nil } ?? ex.weight) : ex.actualWeight,
                actualDuration: prefill ? (ex.actualDuration.flatMap { $0 > 0 ? $0 : nil } ?? ex.duration) : ex.actualDuration
            )
        } ?? [])
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Упражнения") {
                    ForEach(Array(exercises.enumerated()), id: \.offset) { index, exercise in
                        let exerciseModel = availableExercises.first { $0.id == exercise.exerciseId }
                            ?? workout.exercises?.first { $0.exerciseId == exercise.exerciseId }?.exercise
                        VStack(alignment: .leading, spacing: 8) {
                            Text(exerciseModel?.name ?? "Упражнение")
                                .font(.subheadline.bold())

                            HStack(spacing: 8) {
                                ExerciseFieldView(label: "Подх.", value: Binding(
                                    get: { exercises[index].sets ?? 3 },
                                    set: { updateExercise(at: index, sets: $0) }
                                ))

                                ExerciseFieldView(label: "Повт.", value: Binding(
                                    get: { exercises[index].reps ?? 0 },
                                    set: { updateExercise(at: index, reps: .some($0 > 0 ? $0 : nil)) }
                                ))

                                WeightFieldView(label: "Вес", value: Binding(
                                    get: { exercises[index].weight ?? 0 },
                                    set: { updateExercise(at: index, weight: $0 > 0 ? $0 : nil) }
                                ))

                                ExerciseFieldView(label: "Время(с)", value: Binding(
                                    get: { exercises[index].duration ?? 0 },
                                    set: { updateExercise(at: index, duration: $0 > 0 ? $0 : nil) }
                                ))
                            }

                            if workout.status == .inProgress || workout.status == .completed {
                                Text("Фактические значения:")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)

                                HStack(spacing: 8) {
                                    ExerciseFieldView(label: "Подх.", value: Binding(
                                        get: { exercises[index].actualSets ?? 0 },
                                        set: { updateExercise(at: index, actualSets: $0 > 0 ? $0 : nil) }
                                    ))

                                    ExerciseFieldView(label: "Повт.", value: Binding(
                                        get: { exercises[index].actualReps ?? 0 },
                                        set: { updateExercise(at: index, actualReps: $0 > 0 ? $0 : nil) }
                                    ))

                                    WeightFieldView(label: "Вес", value: Binding(
                                        get: { exercises[index].actualWeight ?? 0 },
                                        set: { updateExercise(at: index, actualWeight: $0 > 0 ? $0 : nil) }
                                    ))

                                    ExerciseFieldView(label: "Время(с)", value: Binding(
                                        get: { exercises[index].actualDuration ?? 0 },
                                        set: { updateExercise(at: index, actualDuration: $0 > 0 ? $0 : nil) }
                                    ))
                                }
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
                    .disabled(isSaving)
                }
            }
            .sheet(isPresented: $showExercisePicker) {
                ExercisePickerView { selectedExercises in
                    for selected in selectedExercises {
                        if !availableExercises.contains(where: { $0.id == selected.id }) {
                            availableExercises.append(selected)
                        }
                        let input = WorkoutExerciseInput(
                            exerciseId: selected.id,
                            order: exercises.count,
                            sets: 3,
                            reps: 10,
                            weight: nil,
                            warmupWeight: nil,
                            duration: nil,
                            actualSets: nil,
                            actualReps: nil,
                            actualWeight: nil,
                            actualDuration: nil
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

    private func updateExercise(at index: Int, sets: Int? = nil, reps: Int?? = nil,
                                 weight: Double?? = nil, duration: Int?? = nil,
                                 actualSets: Int?? = nil,
                                 actualReps: Int?? = nil, actualWeight: Double?? = nil,
                                 actualDuration: Int?? = nil) {
        let current = exercises[index]
        exercises[index] = WorkoutExerciseInput(
            exerciseId: current.exerciseId,
            order: current.order,
            sets: sets ?? current.sets,
            reps: reps ?? current.reps,
            weight: weight ?? current.weight,
            warmupWeight: current.warmupWeight,
            duration: duration ?? current.duration,
            actualSets: actualSets ?? current.actualSets,
            actualReps: actualReps ?? current.actualReps,
            actualWeight: actualWeight ?? current.actualWeight,
            actualDuration: actualDuration ?? current.actualDuration
        )
    }

    private func reindex() {
        exercises = exercises.enumerated().map { index, ex in
            WorkoutExerciseInput(
                exerciseId: ex.exerciseId,
                order: index,
                sets: ex.sets,
                reps: ex.reps,
                weight: ex.weight,
                warmupWeight: ex.warmupWeight,
                duration: ex.duration,
                actualSets: ex.actualSets,
                actualReps: ex.actualReps,
                actualWeight: ex.actualWeight,
                actualDuration: ex.actualDuration
            )
        }
    }

    private func save() async {
        isSaving = true
        defer { isSaving = false }

        let body = UpdateWorkoutRequest(
            date: nil,
            status: nil,
            exercises: exercises,
            version: workout.version
        )

        do {
            let _: ScheduledWorkoutModel = try await network.request(
                "/workouts/\(workout.id)",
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
