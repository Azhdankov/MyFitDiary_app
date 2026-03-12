import Foundation

@MainActor
@Observable
class InvitesViewModel {
    var incomingInvites: [InviteModel] = []
    var outgoingInvites: [InviteModel] = []
    var students: [TrainerStudentModel] = []
    var searchResult: SearchUserResult?
    var isLoading = false
    var errorMessage: String?
    var showError = false
    var isSearching = false
    var isSending = false

    private let network = NetworkService.shared

    func loadInvites() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let result: InvitesResponse = try await network.request("/invites")
            incomingInvites = result.received.filter { $0.status == .pending }
            outgoingInvites = result.sent.filter { $0.status == .pending }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func acceptInvite(id: String) async {
        do {
            let body = RespondInviteRequest(action: "accept")
            try await network.requestVoid("/invites/\(id)", method: .PATCH, body: body)
            incomingInvites.removeAll { $0.id == id }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func rejectInvite(id: String) async {
        do {
            let body = RespondInviteRequest(action: "reject")
            try await network.requestVoid("/invites/\(id)", method: .PATCH, body: body)
            incomingInvites.removeAll { $0.id == id }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func cancelInvite(id: String) async {
        do {
            try await network.requestVoid("/invites/\(id)", method: .DELETE)
            outgoingInvites.removeAll { $0.id == id }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func searchUser(nickname: String) async {
        guard !nickname.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        isSearching = true
        searchResult = nil
        defer { isSearching = false }

        let encoded = nickname.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? nickname
        do {
            let users: [SearchUserResult] = try await network.request("/users/search?nickname=\(encoded)")
            searchResult = users.first
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func sendInvite(toNickname: String) async {
        isSending = true
        defer { isSending = false }

        let body = CreateInviteRequest(toNickname: toNickname)

        do {
            let invite: InviteModel = try await network.request("/invites", method: .POST, body: body)
            outgoingInvites.append(invite)
            searchResult = nil
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func loadStudents() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let result: [TrainerStudentModel] = try await network.request("/trainer/students")
            students = result
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func removeStudent(id: String) async {
        do {
            try await network.requestVoid("/trainer/students/\(id)", method: .DELETE)
            students.removeAll { $0.id == id }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
