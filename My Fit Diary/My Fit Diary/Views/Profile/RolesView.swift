import SwiftUI

struct RolesView: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel = ProfileViewModel()
    @State private var isTrainer = false

    var body: some View {
        Form {
            Section("Ваши роли") {
                Toggle("Тренер", isOn: $isTrainer)
            }

            Section {
                ThemedButton("Сохранить", isLoading: viewModel.isSaving) {
                    Task { await save() }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
        }
        .navigationTitle("Роли")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if let user = authManager.currentUser {
                isTrainer = user.hasRole(.trainer)
            }
        }
        .alert("Ошибка", isPresented: $viewModel.showError) {
            Button("OK") { viewModel.showError = false }
        } message: {
            Text(viewModel.errorMessage ?? "Неизвестная ошибка")
        }
    }

    private func save() async {
        var roles: [RoleValue] = [.user]
        if isTrainer { roles.append(.trainer) }

        await viewModel.updateRoles(authManager: authManager, roles: roles)
        if !viewModel.showError {
            dismiss()
        }
    }
}
