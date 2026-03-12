import Foundation

@MainActor
@Observable
class CalendarViewModel {
    var workouts: [ScheduledWorkoutModel] = []
    var selectedDate = Date()
    var currentMonth = Date()
    var isLoading = false
    var errorMessage: String?
    var showError = false
    var studentId: String?

    private let network = NetworkService.shared

    var currentMonthDates: [Date] {
        let calendar = Calendar.current
        guard let range = calendar.range(of: .day, in: .month, for: currentMonth) else { return [] }
        let components = calendar.dateComponents([.year, .month], from: currentMonth)
        return range.compactMap { day -> Date? in
            var dateComponents = components
            dateComponents.day = day
            return calendar.date(from: dateComponents)
        }
    }

    var monthTitle: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "LLLL yyyy"
        return formatter.string(from: currentMonth).capitalized
    }

    var selectedDateWorkouts: [ScheduledWorkoutModel] {
        let dateString = formatDateForAPI(selectedDate)
        return workouts.filter { $0.date.hasPrefix(dateString) }
    }

    func datesWithWorkouts() -> Set<String> {
        Set(workouts.map { String($0.date.prefix(10)) })
    }

    func previousMonth() {
        let calendar = Calendar.current
        if let newDate = calendar.date(byAdding: .month, value: -1, to: currentMonth) {
            currentMonth = newDate
            Task { await loadWorkouts(studentId: self.studentId) }
        }
    }

    func nextMonth() {
        let calendar = Calendar.current
        if let newDate = calendar.date(byAdding: .month, value: 1, to: currentMonth) {
            currentMonth = newDate
            Task { await loadWorkouts(studentId: self.studentId) }
        }
    }

    func loadWorkouts(studentId: String? = nil) async {
        isLoading = true
        defer { isLoading = false }

        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month], from: currentMonth)
        guard let startOfMonth = calendar.date(from: components),
              let endOfMonth = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: startOfMonth) else {
            return
        }

        let from = formatDateForAPI(startOfMonth)
        let to = formatDateForAPI(endOfMonth)

        let endpoint: String
        if let studentId = studentId {
            endpoint = "/trainer/students/\(studentId)/workouts?from=\(from)&to=\(to)"
        } else {
            endpoint = "/workouts?from=\(from)&to=\(to)"
        }

        do {
            let result: [ScheduledWorkoutModel] = try await network.request(endpoint)
            workouts = result
        } catch is CancellationError {
            // Task was cancelled (e.g. during pull-to-refresh) — not an error to show
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func deleteWorkout(id: String) async {
        do {
            try await network.requestVoid("/workouts/\(id)", method: .DELETE)
            workouts.removeAll { $0.id == id }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func formatDateForAPI(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
