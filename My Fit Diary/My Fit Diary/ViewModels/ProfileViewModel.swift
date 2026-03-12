import Foundation

@MainActor
@Observable
class ProfileViewModel {
    var isLoading = false
    var errorMessage: String?
    var showError = false
    var isSaving = false

    private let network = NetworkService.shared

    func updateProfile(authManager: AuthManager, firstName: String, lastName: String, nickname: String) async {
        isSaving = true
        defer { isSaving = false }

        do {
            try await authManager.updateProfile(firstName: firstName, lastName: lastName, nickname: nickname)
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func updateRoles(authManager: AuthManager, roles: [RoleValue]) async {
        isSaving = true
        defer { isSaving = false }

        do {
            try await authManager.updateRoles(roles: roles)
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
