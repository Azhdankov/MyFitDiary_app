import SwiftUI

struct WorkoutDetailView: View {
    let workoutId: String

    @Environment(StudentContext.self) private var studentContext
    @State private var viewModel = WorkoutDetailViewModel()
    @State private var showEditWorkout = false
    @State private var showStatusPicker = false

    var body: some View {
        Group {
            if viewModel.isLoading {
                LoadingView()
            } else if let workout = viewModel.workout {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if workout.hasPendingChanges && studentContext.currentStudentId == nil {
                            pendingChangesBanner(workout: workout)
                        }

                        statusSection(workout: workout)
                        exercisesSection(workout: workout)
                        commentsSection
                    }
                    .padding()
                }
            } else {
                EmptyStateView(
                    icon: "exclamationmark.triangle",
                    title: "Ошибка",
                    subtitle: "Не удалось загрузить тренировку"
                )
            }
        }
        .navigationTitle(viewModel.workout?.template?.name ?? "Тренировка")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if viewModel.workout != nil {
                    Button("Изменить") {
                        showEditWorkout = true
                    }
                }
            }
        }
        .sheet(isPresented: $showEditWorkout) {
            if let workout = viewModel.workout {
                EditWorkoutView(workout: workout) {
                    Task { await viewModel.loadWorkout(id: workoutId) }
                }
            }
        }
        .confirmationDialog("Изменить статус", isPresented: $showStatusPicker) {
            ForEach(WorkoutStatus.allCases, id: \.self) { status in
                Button(status.displayName) {
                    Task { await viewModel.updateStatus(status) }
                }
            }
            Button("Отмена", role: .cancel) {}
        }
        .task {
            await viewModel.loadWorkout(id: workoutId)
        }
        .alert("Ошибка", isPresented: $viewModel.showError) {
            Button("OK") { viewModel.showError = false }
        } message: {
            Text(viewModel.errorMessage ?? "Неизвестная ошибка")
        }
    }

    private func pendingChangesBanner(workout: ScheduledWorkoutModel) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text("Тренер изменил тренировку")
                    .font(.subheadline.bold())
                Spacer()
            }

            if let changedBy = workout.pendingChangedBy {
                Text("Изменил: \(changedBy.nickname)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Show diff of changes
            let diffLines = buildPendingChangesDiff(workout: workout)
            if !diffLines.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Изменения:")
                        .font(.caption.bold())
                    ForEach(diffLines, id: \.self) { line in
                        Text(line)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            HStack(spacing: 12) {
                Button("Принять") {
                    Task { await viewModel.acceptPendingChanges() }
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.green.opacity(0.7))

                Button("Отклонить") {
                    Task { await viewModel.rejectPendingChanges() }
                }
                .buttonStyle(.bordered)
                .tint(Color.red.opacity(0.7))
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func buildPendingChangesDiff(workout: ScheduledWorkoutModel) -> [String] {
        guard let pending = workout.pendingChanges?.value as? [String: Any] else { return [] }
        var lines: [String] = []

        // Status change
        if let newStatus = pending["status"] as? String {
            let statusName = WorkoutStatus(rawValue: newStatus)?.displayName ?? newStatus
            lines.append("Статус: \(workout.status.displayName) \u{2192} \(statusName)")
        }

        // Date change
        if let newDate = pending["date"] as? String {
            let oldDate = String(workout.date.prefix(10))
            if newDate != oldDate {
                lines.append("Дата: \(formatDisplayDate(oldDate)) \u{2192} \(formatDisplayDate(newDate))")
            }
        }

        // Exercise changes
        if let pendingExercises = pending["exercises"] as? [[String: Any]] {
            let currentExercises = workout.exercises ?? []
            for pendingEx in pendingExercises {
                guard let exerciseId = pendingEx["exerciseId"] as? String else { continue }
                let currentEx = currentExercises.first { $0.exerciseId == exerciseId }
                let name = currentEx?.exercise?.name ?? "Упражнение"
                var changes: [String] = []

                compareIntField(old: currentEx?.sets, new: pendingEx["sets"], label: "подходы", changes: &changes)
                compareIntField(old: currentEx?.reps, new: pendingEx["reps"], label: "повторения", changes: &changes)
                compareDoubleField(old: currentEx?.weight, new: pendingEx["weight"], label: "вес", changes: &changes)
                compareIntField(old: currentEx?.duration, new: pendingEx["duration"], label: "время", changes: &changes)

                if !changes.isEmpty {
                    lines.append("\(name): \(changes.joined(separator: ", "))")
                } else if currentEx == nil {
                    lines.append("\(name): добавлено")
                }
            }
        }

        return lines
    }

    private func compareIntField(old: Int?, new: Any?, label: String, changes: inout [String]) {
        if let newVal = (new as? Double).map({ Int($0) }) ?? (new as? Int) {
            let oldVal = old ?? 0
            if newVal != oldVal {
                changes.append("\(label) \(oldVal)\u{2192}\(newVal)")
            }
        }
    }

    private func compareDoubleField(old: Double?, new: Any?, label: String, changes: inout [String]) {
        if let newVal = new as? Double {
            let oldVal = old ?? 0
            if abs(newVal - oldVal) > 0.01 {
                changes.append("\(label) \(String(format: "%.1f", oldVal))\u{2192}\(String(format: "%.1f", newVal))")
            }
        }
    }

    private func statusSection(workout: ScheduledWorkoutModel) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                if workout.hasPendingChanges {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundStyle(.orange)
                    Text("Требует подтверждения")
                        .font(.headline)
                        .foregroundStyle(.orange)
                } else {
                    Image(systemName: workout.status.iconName)
                        .foregroundStyle(statusColor(workout.status))
                    Text(workout.status.displayName)
                        .font(.headline)
                        .foregroundStyle(statusColor(workout.status))
                }

                Spacer()

                if !workout.hasPendingChanges {
                    Button("Изменить статус") {
                        showStatusPicker = true
                    }
                    .font(.caption)
                    .buttonStyle(.bordered)
                }
            }

            let dateStr = String(workout.date.prefix(10))
            Text("Дата: \(formatDisplayDate(dateStr))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color.appSecondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func exercisesSection(workout: ScheduledWorkoutModel) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Упражнения")
                .font(.headline)

            if let exercises = workout.exercises, !exercises.isEmpty {
                ForEach(exercises.sorted(by: { $0.order < $1.order })) { exercise in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(exercise.exercise?.name ?? "Упражнение")
                            .font(.subheadline.bold())

                        HStack(spacing: 16) {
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

                        if exercise.actualSets != nil || exercise.actualReps != nil || exercise.actualWeight != nil || exercise.actualDuration != nil {
                            HStack(spacing: 16) {
                                if let actualSets = exercise.actualSets {
                                    Label("Факт: \(actualSets) подх.", systemImage: "checkmark")
                                }
                                if let actualReps = exercise.actualReps {
                                    Label("\(actualReps) повт.", systemImage: "checkmark")
                                }
                                if let actualWeight = exercise.actualWeight {
                                    Label("\(String(format: "%.1f", actualWeight)) кг", systemImage: "checkmark")
                                }
                                if let actualDuration = exercise.actualDuration, actualDuration > 0 {
                                    Label("\(actualDuration) сек", systemImage: "checkmark")
                                }
                            }
                            .font(.caption)
                            .foregroundStyle(.green)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.appSecondaryBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            } else {
                Text("Нет упражнений")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var commentsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Комментарии (\(viewModel.comments.count))")
                .font(.headline)

            ForEach(viewModel.comments) { comment in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(comment.author?.nickname ?? "Пользователь")
                            .font(.caption.bold())
                        Spacer()
                        Text(formatCommentDate(comment.createdAt))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Text(comment.content)
                        .font(.subheadline)
                }
                .padding(8)
                .background(Color.appSecondaryBackground)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            VStack(alignment: .trailing, spacing: 4) {
                HStack(alignment: .bottom, spacing: 8) {
                    TextField("Комментарий...", text: $viewModel.newComment, axis: .vertical)
                        .lineLimit(3)
                        .padding(10)
                        .background(Color.appSecondaryBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    Button(action: { Task { await viewModel.addComment() } }) {
                        Image(systemName: "paperplane.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 38, height: 38)
                            .background(Color.appAccent)
                            .clipShape(Circle())
                    }
                    .disabled(viewModel.newComment.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                Text("\(viewModel.newComment.count)/100")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .onChange(of: viewModel.newComment) { _, newValue in
                if newValue.count > 100 {
                    viewModel.newComment = String(newValue.prefix(100))
                }
            }
        }
    }

    private func statusColor(_ status: WorkoutStatus) -> Color {
        switch status {
        case .planned: return .blue
        case .inProgress: return .orange
        case .completed: return .green
        case .cancelled: return .red
        }
    }

    private func formatDisplayDate(_ dateStr: String) -> String {
        let inputFormatter = DateFormatter()
        inputFormatter.dateFormat = "yyyy-MM-dd"
        guard let date = inputFormatter.date(from: dateStr) else { return dateStr }
        let outputFormatter = DateFormatter()
        outputFormatter.locale = Locale(identifier: "ru_RU")
        outputFormatter.dateStyle = .long
        return outputFormatter.string(from: date)
    }

    private func formatCommentDate(_ dateStr: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = formatter.date(from: dateStr) else { return dateStr }
        let outputFormatter = DateFormatter()
        outputFormatter.locale = Locale(identifier: "ru_RU")
        outputFormatter.dateFormat = "d MMM, HH:mm"
        return outputFormatter.string(from: date)
    }
}
