import SwiftUI

struct RegisterView: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(\.dismiss) private var dismiss

    @State private var email = ""
    @State private var nickname = ""
    @State private var firstName = ""
    @State private var lastName = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showError = false
    @State private var showVerification = false
    @State private var shouldDismissAfterVerification = false

    private var isValid: Bool {
        !email.isEmpty && !nickname.isEmpty && !firstName.isEmpty &&
        !lastName.isEmpty && !password.isEmpty && password == confirmPassword &&
        password.count >= 6
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text("Регистрация")
                        .font(.largeTitle.bold())
                    Text("Создайте новый аккаунт")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 16) {
                    TextField("Email", text: $email)
                        .textFieldStyle(.roundedBorder)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)

                    TextField("Никнейм", text: $nickname)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)

                    TextField("Имя", text: $firstName)
                        .textFieldStyle(.roundedBorder)
                        .textContentType(.givenName)

                    TextField("Фамилия", text: $lastName)
                        .textFieldStyle(.roundedBorder)
                        .textContentType(.familyName)

                    SecureField("Пароль (мин. 6 символов)", text: $password)
                        .textFieldStyle(.roundedBorder)
                        .textContentType(.newPassword)

                    SecureField("Подтвердите пароль", text: $confirmPassword)
                        .textFieldStyle(.roundedBorder)
                        .textContentType(.newPassword)

                    if !password.isEmpty && !confirmPassword.isEmpty && password != confirmPassword {
                        Text("Пароли не совпадают")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                ThemedButton("Зарегистрироваться", isLoading: isLoading) {
                    Task { await register() }
                }
                .disabled(!isValid)

                Button("Уже есть аккаунт? Войти") {
                    dismiss()
                }
                .font(.subheadline)
                .foregroundStyle(Color.appAccent)
            }
            .padding(.horizontal, 24)
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $showVerification) {
            EmailVerificationView(email: email, onSuccess: {
                shouldDismissAfterVerification = true
                showVerification = false
            })
        }
        .alert("Ошибка", isPresented: $showError) {
            Button("OK") { showError = false }
        } message: {
            Text(errorMessage ?? "Неизвестная ошибка")
        }
        .onChange(of: showVerification) { _, isShowing in
            if !isShowing && shouldDismissAfterVerification {
                dismiss()
            }
        }
    }

    private func register() async {
        isLoading = true
        defer { isLoading = false }

        do {
            try await authManager.register(
                email: email,
                nickname: nickname,
                firstName: firstName,
                lastName: lastName,
                password: password
            )
            showVerification = true
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
