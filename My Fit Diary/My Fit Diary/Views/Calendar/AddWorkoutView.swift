import SwiftUI

struct AddWorkoutView: View {
    @Environment(\.dismiss) private var dismiss

    let selectedDate: Date
    let onSave: () -> Void
    var studentId: String?

    @State private var date: Date
    @State private var selectedTemplate: WorkoutTemplateModel?
    @State private var exercises: [WorkoutExerciseInput] = []
    @State private var availableExercises: [ExerciseModel] = []
    @State private var templates: [WorkoutTemplateModel] = []
    @State private var showExercisePicker = false
    @State private var showTemplatePicker = false
    @State private var isLoading = false
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showError = false
    @State private var isRecurring = false
    @State private var repeatWeeks = 4

    private let network = NetworkService.shared

    init(selectedDate: Date, studentId: String? = nil, onSave: @escaping () -> Void) {
        self.selectedDate = selectedDate
        self.studentId = studentId
        self.onSave = onSave
        self._date = State(initialValue: selectedDate)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Основное") {
                    DatePicker("Дата", selection: $date, displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "ru_RU"))

                    Button("Выбрать из шаблона") {
                        showTemplatePicker = true
                    }

                    if let template = selectedTemplate {
                        HStack {
                            Text("Шаблон:")
                                .foregroundStyle(.secondary)
                            Text(template.name)
                                .fontWeight(.medium)
                        }
                    }
                }

                Section("Повтор") {
                    Toggle("Повторять каждую неделю", isOn: $isRecurring)
                    if isRecurring {
                        Stepper("Недель: \(repeatWeeks)", value: $repeatWeeks, in: 1...52)
                    }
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
                                    set: { newVal in
                                        updateExerciseAt(index, sets: newVal)
                                    }
                                ))

                                ExerciseFieldView(label: "Повт.", value: Binding(
                                    get: { exercises[index].reps ?? 0 },
                                    set: { newVal in
                                        updateExerciseAt(index, reps: .some(newVal > 0 ? newVal : nil))
                                    }
                                ))

                                WeightFieldView(label: "Вес", value: Binding(
                                    get: { exercises[index].weight ?? 0 },
                                    set: { newVal in
                                        updateExerciseAt(index, weight: newVal > 0 ? newVal : nil)
                                    }
                                ))

                                ExerciseFieldView(label: "Время(с)", value: Binding(
                                    get: { exercises[index].duration ?? 0 },
                                    set: { newVal in
                                        updateExerciseAt(index, duration: newVal > 0 ? newVal : nil)
                                    }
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
            .navigationTitle("Новая тренировка")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Сохранить") {
                        Task { await save() }
                    }
                    .disabled(exercises.isEmpty || isSaving)
                }
            }
            .sheet(isPresented: $showExercisePicker) {
                ExercisePickerView(studentId: studentId) { selectedExercises in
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
            .sheet(isPresented: $showTemplatePicker) {
                TemplatePickerView(studentId: studentId) { template in
                    applyTemplate(template)
                }
            }
            .task {
                await loadData()
            }
            .alert("Ошибка", isPresented: $showError) {
                Button("OK") { showError = false }
            } message: {
                Text(errorMessage ?? "Неизвестная ошибка")
            }
        }
    }

    private func loadData() async {
        isLoading = true
        defer { isLoading = false }

        do {
            availableExercises = try await network.request("/exercises")
            templates = try await network.request("/templates")
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    private func applyTemplate(_ template: WorkoutTemplateModel) {
        selectedTemplate = template
        exercises = template.exercises?.map { te in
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
    }

    private func updateExerciseAt(_ index: Int, sets: Int? = nil, reps: Int?? = nil, weight: Double?? = nil, duration: Int?? = nil) {
        let current = exercises[index]
        exercises[index] = WorkoutExerciseInput(
            exerciseId: current.exerciseId,
            order: current.order,
            sets: sets ?? current.sets,
            reps: reps ?? current.reps,
            weight: weight ?? current.weight,
            warmupWeight: current.warmupWeight,
            duration: duration ?? current.duration,
            actualSets: nil,
            actualReps: nil,
            actualWeight: nil,
            actualDuration: nil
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
                actualSets: nil,
                actualReps: nil,
                actualWeight: nil,
                actualDuration: nil
            )
        }
    }

    private func save() async {
        isSaving = true
        defer { isSaving = false }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"

        var datesToCreate: [Date] = [date]
        if isRecurring {
            for week in 1...repeatWeeks {
                if let futureDate = Calendar.current.date(byAdding: .weekOfYear, value: week, to: date) {
                    datesToCreate.append(futureDate)
                }
            }
        }

        do {
            for workoutDate in datesToCreate {
                let body = CreateWorkoutRequest(
                    userId: studentId,
                    templateId: selectedTemplate?.id,
                    date: formatter.string(from: workoutDate),
                    exercises: exercises
                )
                let _: ScheduledWorkoutModel = try await network.request("/workouts", method: .POST, body: body)
            }
            onSave()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}

struct ExerciseFieldView: View {
    let label: String
    @Binding var value: Int

    var body: some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            TextField("", value: $value, format: .number)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.numberPad)
                .frame(width: 60)
                .multilineTextAlignment(.center)
        }
    }
}

struct WeightFieldView: View {
    let label: String
    @Binding var value: Double

    var body: some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            TextField("", value: $value, format: .number)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.decimalPad)
                .frame(width: 70)
                .multilineTextAlignment(.center)
        }
    }
}

struct ExercisePickerView: View {
    @Environment(\.dismiss) private var dismiss
    let studentId: String?
    let onSelect: ([ExerciseModel]) -> Void

    init(studentId: String? = nil, onSelect: @escaping ([ExerciseModel]) -> Void) {
        self.studentId = studentId
        self.onSelect = onSelect
    }

    @State private var exercises: [ExerciseModel] = []
    @State private var isLoading = false
    @State private var searchText = ""
    @State private var showCreateExercise = false
    @State private var selectedExerciseIds: Set<String> = []

    private let network = NetworkService.shared

    var filteredExercises: [ExerciseModel] {
        if searchText.isEmpty { return exercises }
        return exercises.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if filteredExercises.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: searchText.isEmpty ? "dumbbell" : "magnifyingglass")
                            .font(.system(size: 48))
                            .foregroundStyle(.secondary)
                        Text(searchText.isEmpty ? "Нет упражнений" : "Не найдено")
                            .font(.headline)
                        Text(searchText.isEmpty ? "Нажмите «+» чтобы создать первое упражнение" : "Попробуйте другой запрос")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(filteredExercises) { exercise in
                        Button(action: { toggleSelection(exercise) }) {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(exercise.name)
                                        .font(.subheadline)
                                        .foregroundStyle(.primary)
                                    if !exercise.muscleGroup.isEmpty {
                                        Text(exercise.muscleGroup)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                if selectedExerciseIds.contains(exercise.id) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.blue)
                                } else {
                                    Image(systemName: "circle")
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Поиск упражнения")
            .navigationTitle("Выбрать упражнение")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Закрыть") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 16) {
                        if !selectedExerciseIds.isEmpty {
                            Button("Добавить (\(selectedExerciseIds.count))") {
                                let toAdd = exercises.filter { selectedExerciseIds.contains($0.id) }
                                onSelect(toAdd)
                                dismiss()
                            }
                            .fontWeight(.semibold)
                        }
                        Button(action: { showCreateExercise = true }) {
                            Image(systemName: "plus")
                        }
                    }
                }
            }
            .task {
                await loadExercises()
            }
            .sheet(isPresented: $showCreateExercise) {
                AddExerciseView(studentId: studentId) {
                    Task { await loadExercises() }
                }
            }
        }
    }

    private func toggleSelection(_ exercise: ExerciseModel) {
        if selectedExerciseIds.contains(exercise.id) {
            selectedExerciseIds.remove(exercise.id)
        } else {
            selectedExerciseIds.insert(exercise.id)
        }
    }

    private func loadExercises() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let endpoint = studentId.map { "/trainer/students/\($0)/exercises" } ?? "/exercises"
            exercises = try await network.request(endpoint)
        } catch {}
    }
}

struct TemplatePickerView: View {
    @Environment(\.dismiss) private var dismiss
    let studentId: String?
    let onSelect: (WorkoutTemplateModel) -> Void

    init(studentId: String? = nil, onSelect: @escaping (WorkoutTemplateModel) -> Void) {
        self.studentId = studentId
        self.onSelect = onSelect
    }

    @State private var templates: [WorkoutTemplateModel] = []
    @State private var isLoading = false
    @State private var showCreateTemplate = false

    private let network = NetworkService.shared

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if templates.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "doc.text")
                            .font(.system(size: 48))
                            .foregroundStyle(.secondary)
                        Text("Нет шаблонов")
                            .font(.headline)
                        Text("Создайте шаблон в разделе «Шаблоны»")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(templates) { template in
                        Button(action: {
                            onSelect(template)
                            dismiss()
                        }) {
                            VStack(alignment: .leading) {
                                Text(template.name)
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                if !template.description.isEmpty {
                                    Text(template.description)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Text("\(template.exercises?.count ?? 0) упражнений")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Выбрать шаблон")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Закрыть") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { showCreateTemplate = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .task {
                await loadTemplates()
            }
            .sheet(isPresented: $showCreateTemplate) {
                AddTemplateView(studentId: studentId) {
                    Task { await loadTemplates() }
                }
            }
        }
    }

    private func loadTemplates() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let endpoint = studentId.map { "/trainer/students/\($0)/templates" } ?? "/templates"
            templates = try await network.request(endpoint)
        } catch {}
    }
}
