import SwiftUI

struct ProfileView: View {
    @Environment(AuthManager.self) private var authManager
    @State private var showLogoutAlert = false

    var body: some View {
        List {
            if let user = authManager.currentUser {
                Section {
                    HStack(spacing: 16) {
                        AvatarView(initials: user.initials, size: 70)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(user.displayName)
                                .font(.title3.bold())

                            Text("@\(user.nickname)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)

                            Text(user.email)
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            HStack(spacing: 4) {
                                ForEach(user.roleValues) { role in
                                    Text(role.displayName)
                                        .font(.caption2)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 2)
                                        .background(role == .trainer ? Color.orange.opacity(0.2) : Color.blue.opacity(0.2))
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }

                Section("Настройки профиля") {
                    NavigationLink {
                        EditProfileView()
                    } label: {
                        Label("Редактировать профиль", systemImage: "pencil")
                    }

                    NavigationLink {
                        RolesView()
                    } label: {
                        Label("Роли", systemImage: "person.2")
                    }
                }

                Section("Связи") {
                    NavigationLink {
                        InvitesView()
                    } label: {
                        Label("Приглашения", systemImage: "envelope")
                    }

                    if user.hasRole(.trainer) {
                        NavigationLink(value: ProfileRoute.studentsList) {
                            Label("Мои ученики", systemImage: "person.3")
                        }
                    }
                }

                Section("Приложение") {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Label("Настройки", systemImage: "gear")
                    }
                }

                Section {
                    Button(role: .destructive) {
                        showLogoutAlert = true
                    } label: {
                        Label("Выйти", systemImage: "rectangle.portrait.and.arrow.right")
                            .foregroundStyle(.red)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
//        .navigationTitle("Профиль")
        .navigationDestination(for: ProfileRoute.self) { route in
            if case .studentsList = route {
                StudentsListView()
            }
        }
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
