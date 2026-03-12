import SwiftUI

struct LoginView: View {
    @Environment(AuthManager.self) private var authManager

    @State private var email = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showError = false
    @State private var showVerificationFromLogin = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer().frame(height: 40)

                VStack(spacing: 8) {
                    Text("My Fit Diary")
                        .font(.largeTitle.bold())
                    Text("Войдите в аккаунт")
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

                    SecureField("Пароль", text: $password)
                        .textFieldStyle(.roundedBorder)
                        .textContentType(.password)
                }

                ThemedButton("Войти", isLoading: isLoading) {
                    Task { await login() }
                }
                .disabled(email.isEmpty || password.isEmpty)

                NavigationLink {
                    RegisterView()
                } label: {
                    Text("Нет аккаунта? Зарегистрироваться")
                        .font(.subheadline)
                        .foregroundStyle(Color.appAccent)
                }
            }
            .padding(.horizontal, 24)
        }
        .navigationBarHidden(true)
        .alert("Ошибка", isPresented: $showError) {
            Button("OK") { showError = false }
        } message: {
            Text(errorMessage ?? "Неизвестная ошибка")
        }
        .navigationDestination(isPresented: $showVerificationFromLogin) {
            EmailVerificationView(email: email, onSuccess: {
                showVerificationFromLogin = false
            })
        }
    }

    private func login() async {
        isLoading = true
        defer { isLoading = false }

        do {
            try await authManager.login(email: email, password: password)
        } catch NetworkError.emailNotVerified {
            showVerificationFromLogin = true
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
