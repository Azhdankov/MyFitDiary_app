import SwiftUI

struct HistoryView: View {
    @Environment(StudentContext.self) private var studentContext
    @State private var viewModel = HistoryViewModel()

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.workouts.isEmpty {
                LoadingView()
            } else if viewModel.workouts.isEmpty {
                EmptyStateView(
                    icon: "clock.arrow.circlepath",
                    title: "Нет истории",
                    subtitle: studentContext.currentStudentId != nil
                        ? "У ученика нет завершённых тренировок"
                        : "Завершённые тренировки появятся здесь"
                )
            } else {
                List {
                    ForEach(viewModel.groupedByMonth) { group in
                        Section(group.title) {
                            ForEach(group.workouts) { workout in
                                NavigationLink(value: workout.id) {
                                    HistoryRowView(workout: workout)
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("История")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: String.self) { workoutId in
            HistoryDetailView(workoutId: workoutId)
        }
        .task {
            await viewModel.loadHistory(studentId: studentContext.currentStudentId)
        }
        .refreshable {
            await viewModel.loadHistory(studentId: studentContext.currentStudentId)
        }
        .alert("Ошибка", isPresented: $viewModel.showError) {
            Button("OK") { viewModel.showError = false }
        } message: {
            Text(viewModel.errorMessage ?? "Неизвестная ошибка")
        }
    }
}

struct HistoryRowView: View {
    let workout: ScheduledWorkoutModel

    var body: some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .font(.title3)

            VStack(alignment: .leading, spacing: 4) {
                Text(workout.template?.name ?? "Тренировка")
                    .font(.subheadline.bold())

                HStack(spacing: 8) {
                    Text(formatDate(workout.date))
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let exercises = workout.exercises {
                        Text("\(exercises.count) упр.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 2)
    }

    private func formatDate(_ dateStr: String) -> String {
        let inputFormatter = DateFormatter()
        inputFormatter.dateFormat = "yyyy-MM-dd"
        let cleanDate = String(dateStr.prefix(10))
        guard let date = inputFormatter.date(from: cleanDate) else { return cleanDate }
        let outputFormatter = DateFormatter()
        outputFormatter.locale = Locale(identifier: "ru_RU")
        outputFormatter.dateFormat = "d MMMM"
        return outputFormatter.string(from: date)
    }
}
