import SwiftUI

struct EditProfileView: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel = ProfileViewModel()
    @State private var firstName = ""
    @State private var lastName = ""
    @State private var nickname = ""

    var body: some View {
        Form {
            Section("Личные данные") {
                TextField("Имя", text: $firstName)
                    .textContentType(.givenName)

                TextField("Фамилия", text: $lastName)
                    .textContentType(.familyName)

                TextField("Никнейм", text: $nickname)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            }

            Section {
                ThemedButton("Сохранить", isLoading: viewModel.isSaving) {
                    Task {
                        await viewModel.updateProfile(
                            authManager: authManager,
                            firstName: firstName,
                            lastName: lastName,
                            nickname: nickname
                        )
                        if !viewModel.showError {
                            dismiss()
                        }
                    }
                }
                .disabled(firstName.isEmpty || lastName.isEmpty || nickname.isEmpty)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
        }
        .navigationTitle("Редактировать профиль")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if let user = authManager.currentUser {
                firstName = user.firstName
                lastName = user.lastName
                nickname = user.nickname
            }
        }
        .alert("Ошибка", isPresented: $viewModel.showError) {
            Button("OK") { viewModel.showError = false }
        } message: {
            Text(viewModel.errorMessage ?? "Неизвестная ошибка")
        }
    }
}
