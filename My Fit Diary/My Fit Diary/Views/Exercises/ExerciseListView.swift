import SwiftUI

struct ExerciseListView: View {
    @Environment(StudentContext.self) private var studentContext
    @State private var viewModel = ExerciseListViewModel()
    @State private var showAddExercise = false
    @State private var exerciseToEdit: ExerciseModel?
    @State private var showCannotDeleteAlert = false

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.exercises.isEmpty {
                LoadingView()
            } else if viewModel.filteredExercises.isEmpty {
                if viewModel.searchText.isEmpty {
                    EmptyStateView(
                        icon: "dumbbell",
                        title: "Нет упражнений",
                        subtitle: studentContext.currentStudentId != nil
                            ? "У ученика пока нет упражнений"
                            : "Добавьте своё первое упражнение"
                    )
                } else {
                    EmptyStateView(
                        icon: "magnifyingglass",
                        title: "Не найдено",
                        subtitle: "Попробуйте другой запрос"
                    )
                }
            } else {
                List {
                    ForEach(viewModel.filteredExercises) { exercise in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(exercise.name)
                                .font(.body)

                            if !exercise.muscleGroup.isEmpty {
                                Text(exercise.muscleGroup)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            if !exercise.description.isEmpty {
                                Text(exercise.description)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                        }
                        .padding(.vertical, 2)
                        .swipeActions(edge: .leading) {
                            if studentContext.currentStudentId == nil {
                                Button("Изменить") {
                                    exerciseToEdit = exercise
                                }
                                .tint(.blue)
                            }
                        }
                    }
                    .onDelete { indexSet in
                        guard studentContext.currentStudentId == nil else {
                            showCannotDeleteAlert = true
                            return
                        }
                        let exercisesToDelete = indexSet.map { viewModel.filteredExercises[$0] }
                        for exercise in exercisesToDelete {
                            Task { await viewModel.deleteExercise(id: exercise.id) }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .contentMargins(.bottom, 80, for: .scrollContent)
            }
        }
        .searchable(text: $viewModel.searchText, prompt: "Поиск по названию")
        .navigationTitle("Упражнения")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAddExercise) {
            AddExerciseView(studentId: studentContext.currentStudentId) {
                Task { await viewModel.loadExercises(studentId: studentContext.currentStudentId) }
            }
        }
        .sheet(item: $exerciseToEdit) { exercise in
            AddExerciseView(exercise: exercise) {
                Task { await viewModel.loadExercises(studentId: studentContext.currentStudentId) }
            }
        }
        .task {
            await viewModel.loadExercises(studentId: studentContext.currentStudentId)
        }
        .refreshable {
            await viewModel.loadExercises(studentId: studentContext.currentStudentId)
        }
        .overlay(alignment: .bottomTrailing) {
            Button(action: { showAddExercise = true }) {
                Image(systemName: "plus")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(Color.appAccent)
                    .clipShape(Circle())
                    .shadow(color: Color.appAccent.opacity(0.4), radius: 8, x: 0, y: 4)
            }
            .padding(.trailing, 20)
            .padding(.bottom, 20)
        }
        .alert("Ошибка", isPresented: $viewModel.showError) {
            Button("OK") { viewModel.showError = false }
        } message: {
            Text(viewModel.errorMessage ?? "Неизвестная ошибка")
        }
        .alert("Удаление невозможно", isPresented: $showCannotDeleteAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Вы не можете удалить упражнение ученика. Для удаления обратитесь к своему ученику.")
        }
    }
}
