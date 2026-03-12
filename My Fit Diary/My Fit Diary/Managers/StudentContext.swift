import Foundation

@MainActor
@Observable
class StudentContext {
    var currentStudentId: String?
    var currentStudentName: String?
    var selectedTab: Int = 0
}
