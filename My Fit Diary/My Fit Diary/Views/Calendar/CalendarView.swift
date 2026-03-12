import SwiftUI

struct CalendarView: View {
    @Environment(StudentContext.self) private var studentContext
    @State private var viewModel = CalendarViewModel()
    @State private var showAddWorkout = false
    @State private var showCannotDeleteAlert = false

    private let columns = Array(repeating: GridItem(.flexible()), count: 7)
    private let weekdays = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]

    var body: some View {
        VStack(spacing: 0) {
            // CARD
            VStack(spacing: 0) {
                // Month navigation
                HStack {
                    Button(action: { viewModel.previousMonth() }) {
                        Image(systemName: "chevron.left")
                            .font(.title3)
                    }

                    Spacer()

                    Text(viewModel.monthTitle)
                        .font(.title3.bold())

                    Spacer()

                    Button(action: { viewModel.nextMonth() }) {
                        Image(systemName: "chevron.right")
                            .font(.title3)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)

                // Weekday headers
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(weekdays, id: \.self) { day in
                        Text(day)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)

                // Calendar grid
                let datesWithWorkouts = viewModel.datesWithWorkouts()
                let calendar = Calendar.current
                let firstDayOfMonth = viewModel.currentMonthDates.first ?? Date()
                let firstWeekday = (calendar.component(.weekday, from: firstDayOfMonth) + 5) % 7

                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(0..<firstWeekday, id: \.self) { _ in
                        Text("")
                            .frame(height: 40)
                    }

                    ForEach(viewModel.currentMonthDates, id: \.self) { date in
                        let dayString = viewModel.formatDateForAPI(date)
                        let isSelected = calendar.isDate(date, inSameDayAs: viewModel.selectedDate)
                        let hasWorkout = datesWithWorkouts.contains(dayString)
                        let isToday = calendar.isDateInToday(date)

                        Button(action: { viewModel.selectedDate = date }) {
                            VStack(spacing: 2) {
                                Text("\(calendar.component(.day, from: date))")
                                    .font(.system(size: 16, weight: isToday ? .bold : .regular))
                                    .foregroundStyle(isSelected ? .white : (isToday ? Color.appAccent : .primary))

                                Circle()
                                    .fill(hasWorkout ? Color.appAccent : .clear)
                                    .frame(width: 6, height: 6)
                            }
                            .frame(width: 36, height: 40)
                            .background(
                                Circle()
                                    .fill(isSelected ? Color.appAccent : .clear)
                                    .frame(width: 36, height: 36)
                            )
                        }
                    }
                }
                .padding(.horizontal)

            }
            .padding(.vertical, 12)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 2)
            .padding(.horizontal, 16)
            .padding(.top, 12)

            // Workouts for selected date
            if viewModel.isLoading {
                VStack {
                    Spacer()
                    LoadingView()
                    Spacer()
                }
            } else if viewModel.selectedDateWorkouts.isEmpty {
                VStack {
                    Spacer()
                    EmptyStateView(
                        icon: "calendar.badge.plus",
                        title: "Нет тренировок",
                        subtitle: studentContext.currentStudentId != nil
                            ? "Добавьте тренировку для ученика на этот день"
                            : "Добавьте тренировку на этот день"
                    )
                    Spacer()
                }
            } else {
                List {
                    ForEach(viewModel.selectedDateWorkouts) { workout in
                        NavigationLink {
                            WorkoutDetailView(workoutId: workout.id)
                        } label: {
                            WorkoutRowView(workout: workout)
                        }
                    }
                    .onDelete { indexSet in
                        guard studentContext.currentStudentId == nil else {
                            showCannotDeleteAlert = true
                            return
                        }
                        let workoutsToDelete = indexSet.map { viewModel.selectedDateWorkouts[$0] }
                        for workout in workoutsToDelete {
                            Task { await viewModel.deleteWorkout(id: workout.id) }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .contentMargins(.bottom, 80, for: .scrollContent)
                .refreshable {
                    await viewModel.loadWorkouts(studentId: studentContext.currentStudentId)
                }
            }
        }
        .background(Color(UIColor.systemGroupedBackground))
//        .navigationTitle("Планы")
//        .navigationBarTitleDisplayMode(.inline)
//        .toolbarBackground(Color.appBackground, for: .navigationBar)
//        .toolbarBackground(.visible, for: .navigationBar)
        .sheet(isPresented: $showAddWorkout) {
            AddWorkoutView(selectedDate: viewModel.selectedDate, studentId: studentContext.currentStudentId) {
                Task { await viewModel.loadWorkouts(studentId: studentContext.currentStudentId) }
            }
        }
        .onChange(of: studentContext.currentStudentId) { _, newValue in
            viewModel.workouts = []
            viewModel.studentId = newValue
        }
        .task(id: studentContext.currentStudentId) {
            viewModel.studentId = studentContext.currentStudentId
            await viewModel.loadWorkouts(studentId: studentContext.currentStudentId)
        }
        .overlay(alignment: .bottomTrailing) {
            Button(action: { showAddWorkout = true }) {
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
            Text("Вы не можете удалить тренировку ученика. Обратитесь к ученику или измените статус тренировки на «Отменено».")
        }
    }
}

struct WorkoutRowView: View {
    let workout: ScheduledWorkoutModel

    var body: some View {
        HStack {
            Image(systemName: workout.status.iconName)
                .foregroundStyle(statusColor)
                .font(.title3)

            VStack(alignment: .leading, spacing: 4) {
                Text(workout.template?.name ?? "Тренировка")
                    .font(.headline)

                HStack(spacing: 8) {
                    Text(workout.status.displayName)
                        .font(.caption)
                        .foregroundStyle(statusColor)

                    if let exercises = workout.exercises {
                        Text("\(exercises.count) упр.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            if workout.hasPendingChanges {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(.orange)
            }
        }
        .padding(.vertical, 4)
    }

    private var statusColor: Color {
        switch workout.status {
        case .planned: return .blue
        case .inProgress: return .orange
        case .completed: return .green
        case .cancelled: return .red
        }
    }
}
