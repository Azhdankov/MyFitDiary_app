import SwiftUI

struct ProfileSetupView: View {
    @Environment(AuthManager.self) private var authManager

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showError = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    Spacer().frame(height: 40)

                    VStack(spacing: 8) {
                        Image(systemName: "person.crop.circle.badge.plus")
                            .font(.system(size: 60))
                            .foregroundStyle(Color.appAccent)

                        Text("Заполните профиль")
                            .font(.title2.bold())

                        Text("Укажите ваше имя и фамилию")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    VStack(spacing: 16) {
                        TextField("Имя", text: $firstName)
                            .textFieldStyle(.roundedBorder)
                            .textContentType(.givenName)

                        TextField("Фамилия", text: $lastName)
                            .textFieldStyle(.roundedBorder)
                            .textContentType(.familyName)
                    }

                    ThemedButton("Сохранить", isLoading: isLoading) {
                        Task { await save() }
                    }
                    .disabled(firstName.isEmpty || lastName.isEmpty)
                }
                .padding(.horizontal, 24)
            }
            .navigationTitle("Настройка профиля")
            .alert("Ошибка", isPresented: $showError) {
                Button("OK") { showError = false }
            } message: {
                Text(errorMessage ?? "Неизвестная ошибка")
            }
        }
    }

    private func save() async {
        isLoading = true
        defer { isLoading = false }

        do {
            try await authManager.updateProfile(
                firstName: firstName,
                lastName: lastName,
                nickname: authManager.currentUser?.nickname ?? ""
            )
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
