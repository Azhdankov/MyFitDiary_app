import SwiftUI

struct SearchUserView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AuthManager.self) private var authManager

    let onInviteSent: () -> Void

    @State private var viewModel = InvitesViewModel()
    @State private var nickname = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    Text("Поиск пользователя")
                        .font(.headline)

                    Text(searchHint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top)

                HStack {
                    TextField("Введите никнейм", text: $nickname)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)

                    Button("Найти") {
                        Task { await viewModel.searchUser(nickname: nickname) }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(nickname.isEmpty || viewModel.isSearching)
                }
                .padding(.horizontal)

                if viewModel.isSearching {
                    ProgressView()
                } else if let user = viewModel.searchResult {
                    VStack(spacing: 12) {
                        HStack(spacing: 12) {
                            AvatarView(initials: user.initials, size: 50)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(user.displayName)
                                    .font(.headline)
                                Text("@\(user.nickname)")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)

                                HStack(spacing: 4) {
                                    ForEach(user.roles, id: \.self) { role in
                                        Text(role.displayName)
                                            .font(.caption2)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(role == .trainer ? Color.orange.opacity(0.2) : Color.blue.opacity(0.2))
                                            .clipShape(Capsule())
                                    }
                                }
                            }

                            Spacer()
                        }
                        .padding()
                        .background(Color.appSecondaryBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        ThemedButton("Пригласить", isLoading: viewModel.isSending) {
                            Task {
                                await viewModel.sendInvite(toNickname: user.nickname)
                                if !viewModel.showError {
                                    onInviteSent()
                                    dismiss()
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                Spacer()
            }
            .navigationTitle("Поиск")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Закрыть") { dismiss() }
                }
            }
            .alert("Ошибка", isPresented: $viewModel.showError) {
                Button("OK") { viewModel.showError = false }
            } message: {
                Text(viewModel.errorMessage ?? "Неизвестная ошибка")
            }
        }
    }

    private var searchHint: String {
        if let user = authManager.currentUser {
            if user.hasRole(.trainer) {
                return "Найдите ученика по никнейму"
            }
        }
        return "Найдите тренера по никнейму"
    }
}
