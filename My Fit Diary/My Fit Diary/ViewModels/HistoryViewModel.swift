import Foundation

@MainActor
@Observable
class HistoryViewModel {
    var workouts: [ScheduledWorkoutModel] = []
    var isLoading = false
    var errorMessage: String?
    var showError = false

    private let network = NetworkService.shared

    struct MonthGroup: Identifiable {
        let id: String
        let title: String
        let workouts: [ScheduledWorkoutModel]
    }

    var groupedByMonth: [MonthGroup] {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "LLLL yyyy"

        let inputFormatter = DateFormatter()
        inputFormatter.dateFormat = "yyyy-MM-dd"

        var groups: [String: [ScheduledWorkoutModel]] = [:]
        var order: [String] = []

        for workout in workouts {
            let dateStr = String(workout.date.prefix(10))
            guard let date = inputFormatter.date(from: dateStr) else { continue }
            let monthKey = formatter.string(from: date).capitalized
            if groups[monthKey] == nil {
                groups[monthKey] = []
                order.append(monthKey)
            }
            groups[monthKey]?.append(workout)
        }

        return order.map { key in
            MonthGroup(id: key, title: key, workouts: groups[key] ?? [])
        }
    }

    func loadHistory(studentId: String? = nil) async {
        isLoading = true
        defer { isLoading = false }

        do {
            let endpoint: String
            if let studentId = studentId {
                endpoint = "/trainer/students/\(studentId)/workouts?status=COMPLETED"
            } else {
                endpoint = "/workouts?status=COMPLETED"
            }
            let result: [ScheduledWorkoutModel] = try await network.request(endpoint)
            workouts = result.sorted { $0.date > $1.date }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
