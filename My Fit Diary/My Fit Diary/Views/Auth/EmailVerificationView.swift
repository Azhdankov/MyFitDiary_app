import SwiftUI

struct EmailVerificationView: View {
    @Environment(AuthManager.self) private var authManager

    let email: String
    var onSuccess: (() -> Void)? = nil

    @State private var code = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showError = false
    @State private var resendCooldown = 0
    @State private var timer: Timer?
    @State private var isVerified = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer().frame(height: 40)

                VStack(spacing: 8) {
                    Image(systemName: "envelope.badge")
                        .font(.system(size: 60))
                        .foregroundStyle(Color.appAccent)

                    Text("Подтверждение email")
                        .font(.title2.bold())

                    Text("Мы отправили код на\n\(email)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                TextField("Введите 6-значный код", text: $code)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .font(.title3.monospaced())
                    .onChange(of: code) { _, newValue in
                        code = String(newValue.prefix(6)).filter { $0.isNumber }
                    }

                ThemedButton("Подтвердить", isLoading: isLoading) {
                    Task { await verify() }
                }
                .disabled(code.count != 6)

                Button(action: { Task { await resend() } }) {
                    if resendCooldown > 0 {
                        Text("Отправить повторно (\(resendCooldown)с)")
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Отправить код повторно")
                            .foregroundStyle(Color.appAccent)
                    }
                }
                .disabled(resendCooldown > 0)
                .font(.subheadline)
            }
            .padding(.horizontal, 24)
        }
        .navigationBarTitleDisplayMode(.inline)
        .alert("Ошибка", isPresented: $showError) {
            Button("OK") { showError = false }
        } message: {
            Text(errorMessage ?? "Неизвестная ошибка")
        }
        .alert("Email подтверждён", isPresented: $isVerified) {
            Button("Войти") {
                onSuccess?()
            }
        } message: {
            Text("Ваш email успешно подтверждён. Теперь вы можете войти в приложение.")
        }
        .onDisappear {
            timer?.invalidate()
        }
    }

    private func verify() async {
        isLoading = true
        defer { isLoading = false }

        do {
            try await authManager.verifyEmail(email: email, code: code)
            isVerified = true
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    private func resend() async {
        do {
            try await authManager.resendVerification(email: email)
            startCooldown()
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    private func startCooldown() {
        resendCooldown = 60
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            Task { @MainActor in
                if resendCooldown > 0 {
                    resendCooldown -= 1
                } else {
                    timer?.invalidate()
                }
            }
        }
    }
}
