import SwiftUI

struct StudentWorkoutsView: View {
    let student: UserResponse
    let studentId: String

    @Environment(StudentContext.self) private var studentContext
    @State private var viewModel = CalendarViewModel()
    @State private var showAddWorkout = false

    private let columns = Array(repeating: GridItem(.flexible()), count: 7)
    private let weekdays = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]

    var body: some View {
        VStack(spacing: 0) {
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

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(weekdays, id: \.self) { day in
                    Text(day)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal)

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

            Divider()
                .padding(.vertical, 8)

            if viewModel.isLoading {
                LoadingView()
            } else if viewModel.selectedDateWorkouts.isEmpty {
                EmptyStateView(
                    icon: "calendar.badge.plus",
                    title: "Нет тренировок",
                    subtitle: "Добавьте тренировку для ученика"
                )
            } else {
                List {
                    ForEach(viewModel.selectedDateWorkouts) { workout in
                        NavigationLink {
                            WorkoutDetailView(workoutId: workout.id)
                        } label: {
                            WorkoutRowView(workout: workout)
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle(student.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAddWorkout) {
            AddWorkoutView(selectedDate: viewModel.selectedDate, studentId: studentId) {
                Task { await viewModel.loadWorkouts(studentId: studentId) }
            }
        }
        .onAppear {
            studentContext.currentStudentId = studentId
            studentContext.currentStudentName = student.displayName
        }
        .task {
            await viewModel.loadWorkouts(studentId: studentId)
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
    }
}
