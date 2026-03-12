import SwiftUI

struct TemplateDetailView: View {
    let studentId: String?
    let onUpdate: () -> Void

    @State private var currentTemplate: WorkoutTemplateModel
    @State private var showEditTemplate = false

    init(template: WorkoutTemplateModel, studentId: String? = nil, onUpdate: @escaping () -> Void) {
        self._currentTemplate = State(initialValue: template)
        self.studentId = studentId
        self.onUpdate = onUpdate
    }
    @State private var showAddWorkout = false
    @State private var showDeleteAlert = false
    @State private var errorMessage: String?
    @State private var showError = false

    private let network = NetworkService.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if !currentTemplate.description.isEmpty {
                    Text(currentTemplate.description)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Упражнения")
                        .font(.headline)
                        .padding(.horizontal)

                    if let exercises = currentTemplate.exercises?.sorted(by: { $0.order < $1.order }), !exercises.isEmpty {
                        ForEach(exercises) { exercise in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(exercise.exercise?.name ?? "Упражнение")
                                        .font(.subheadline.bold())

                                    HStack(spacing: 12) {
                                        if let sets = exercise.sets, sets > 0 {
                                            Label("\(sets) подх.", systemImage: "repeat")
                                        }
                                        if let reps = exercise.reps, reps > 0 {
                                            Label("\(reps) повт.", systemImage: "figure.strengthtraining.traditional")
                                        }
                                        if let weight = exercise.weight, weight > 0 {
                                            Label("\(String(format: "%.1f", weight)) кг", systemImage: "scalemass")
                                        }
                                        if let duration = exercise.duration, duration > 0 {
                                            Label("\(duration) сек", systemImage: "timer")
                                        }
                                    }
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                }

                                Spacer()

                                Text("#\(exercise.order + 1)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding()
                            .background(Color.appSecondaryBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .padding(.horizontal)
                        }
                    } else {
                        Text("Нет упражнений")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal)
                    }
                }

                VStack(spacing: 12) {
                    ThemedButton("Назначить на день") {
                        showAddWorkout = true
                    }

                    SecondaryButton(title: "Редактировать") {
                        showEditTemplate = true
                    }

                    if studentId == nil {
                        Button("Удалить шаблон", role: .destructive) {
                            showDeleteAlert = true
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal)
                .padding(.top, 8)
            }
            .padding(.vertical)
        }
        .navigationTitle(currentTemplate.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showEditTemplate, onDismiss: {
            Task { await reloadTemplate() }
        }) {
            EditTemplateView(template: currentTemplate, studentId: studentId) {
                onUpdate()
            }
        }
        .sheet(isPresented: $showAddWorkout) {
            AddWorkoutFromTemplateView(template: currentTemplate)
        }
        .alert("Удалить шаблон?", isPresented: $showDeleteAlert) {
            Button("Удалить", role: .destructive) {
                Task { await deleteTemplate() }
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Это действие нельзя отменить")
        }
        .alert("Ошибка", isPresented: $showError) {
            Button("OK") { showError = false }
        } message: {
            Text(errorMessage ?? "Неизвестная ошибка")
        }
    }

    private func reloadTemplate() async {
        do {
            let endpoint = studentId.map {
                "/trainer/students/\($0)/templates/\(currentTemplate.id)"
            } ?? "/templates/\(currentTemplate.id)"
            let updated: WorkoutTemplateModel = try await network.request(endpoint)
            currentTemplate = updated
            onUpdate()
        } catch {}
    }

    private func deleteTemplate() async {
        do {
            try await network.requestVoid("/templates/\(currentTemplate.id)", method: .DELETE)
            onUpdate()
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}

struct AddWorkoutFromTemplateView: View {
    @Environment(\.dismiss) private var dismiss

    let template: WorkoutTemplateModel

    @State private var selectedDate = Date()
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showError = false

    private let network = NetworkService.shared

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Дата тренировки", selection: $selectedDate, displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "ru_RU"))
                }

                Section("Упражнения из шаблона") {
                    if let exercises = template.exercises?.sorted(by: { $0.order < $1.order }) {
                        ForEach(exercises) { exercise in
                            HStack {
                                Text(exercise.exercise?.name ?? "Упражнение")
                                    .font(.subheadline)
                                Spacer()
                                Text("\(exercise.sets ?? 0)x\(exercise.reps ?? 0)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Назначить на день")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Создать") {
                        Task { await save() }
                    }
                    .disabled(isSaving)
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

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"

        let exercises = template.exercises?.map { te in
            WorkoutExerciseInput(
                exerciseId: te.exerciseId,
                order: te.order,
                sets: te.sets,
                reps: te.reps,
                weight: te.weight,
                warmupWeight: te.warmupWeight,
                duration: te.duration,
                actualSets: nil,
                actualReps: nil,
                actualWeight: nil,
                actualDuration: nil
            )
        } ?? []

        let body = CreateWorkoutRequest(
            userId: nil,
            templateId: template.id,
            date: formatter.string(from: selectedDate),
            exercises: exercises
        )

        do {
            let _: ScheduledWorkoutModel = try await network.request("/workouts", method: .POST, body: body)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
