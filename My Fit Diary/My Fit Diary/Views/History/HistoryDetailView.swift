import SwiftUI

struct HistoryDetailView: View {
    let workoutId: String

    @State private var viewModel = WorkoutDetailViewModel()

    var body: some View {
        Group {
            if viewModel.isLoading {
                LoadingView()
            } else if let workout = viewModel.workout {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        // Status
                        HStack {
                            Image(systemName: workout.status.iconName)
                                .foregroundStyle(.green)
                            Text(workout.status.displayName)
                                .font(.headline)
                                .foregroundStyle(.green)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.green.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        // Date
                        let dateStr = String(workout.date.prefix(10))
                        Text("Дата: \(formatDisplayDate(dateStr))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        // Exercises
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Упражнения")
                                .font(.headline)

                            if let exercises = workout.exercises?.sorted(by: { $0.order < $1.order }) {
                                ForEach(exercises) { exercise in
                                    VStack(alignment: .leading, spacing: 6) {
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

                                        if exercise.actualSets != nil || exercise.actualReps != nil || exercise.actualWeight != nil {
                                            HStack(spacing: 16) {
                                                Text("Факт:")
                                                    .font(.caption.bold())
                                                if let actualSets = exercise.actualSets {
                                                    Text("\(actualSets) подх.")
                                                }
                                                if let actualReps = exercise.actualReps {
                                                    Text("\(actualReps) повт.")
                                                }
                                                if let actualWeight = exercise.actualWeight {
                                                    Text("\(String(format: "%.1f", actualWeight)) кг")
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
                            }
                        }

                        // Comments
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Комментарии (\(viewModel.comments.count))")
                                .font(.headline)

                            if viewModel.comments.isEmpty {
                                Text("Нет комментариев")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            } else {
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
                            }

                            // Add comment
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
        .task {
            await viewModel.loadWorkout(id: workoutId)
        }
        .alert("Ошибка", isPresented: $viewModel.showError) {
            Button("OK") { viewModel.showError = false }
        } message: {
            Text(viewModel.errorMessage ?? "Неизвестная ошибка")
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
