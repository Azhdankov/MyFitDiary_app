import SwiftUI

struct SettingsView: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(ThemeManager.self) private var themeManager
    @State private var showLogoutAlert = false

    var body: some View {
        List {
            Section("Оформление") {
                HStack {
                    Label("Тёмная тема", systemImage: themeManager.isDarkMode ? "moon.fill" : "sun.max.fill")

                    Spacer()

                    Toggle("", isOn: Binding(
                        get: { themeManager.isDarkMode },
                        set: { _ in themeManager.toggle() }
                    ))
                }
            }

            Section("О приложении") {
                HStack {
                    Text("Версия")
                    Spacer()
                    Text("1.0.0")
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text("Платформа")
                    Spacer()
                    Text("iOS 17+")
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                Button(role: .destructive) {
                    showLogoutAlert = true
                } label: {
                    Label("Выйти из аккаунта", systemImage: "rectangle.portrait.and.arrow.right")
                        .foregroundStyle(.red)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Настройки")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Выход", isPresented: $showLogoutAlert) {
            Button("Выйти", role: .destructive) {
                Task { await authManager.logout() }
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Вы уверены, что хотите выйти?")
        }
    }
}
