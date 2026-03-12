import SwiftUI

struct InvitesView: View {
    @State private var viewModel = InvitesViewModel()
    @State private var showSearchUser = false

    var body: some View {
        Group {
            if viewModel.isLoading {
                LoadingView()
            } else {
                List {
                    if !viewModel.incomingInvites.isEmpty {
                        Section("Входящие") {
                            ForEach(viewModel.incomingInvites) { invite in
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(invite.from?.nickname ?? "Пользователь")
                                            .font(.subheadline.bold())
                                        if let from = invite.from {
                                            Text("@\(from.nickname)")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }

                                    Spacer()

                                    HStack(spacing: 8) {
                                        Button(action: {
                                            Task { await viewModel.acceptInvite(id: invite.id) }
                                        }) {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundStyle(.green)
                                                .font(.title3)
                                        }
                                        .buttonStyle(.plain)

                                        Button(action: {
                                            Task { await viewModel.rejectInvite(id: invite.id) }
                                        }) {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundStyle(.red)
                                                .font(.title3)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }

                    if !viewModel.outgoingInvites.isEmpty {
                        Section("Исходящие") {
                            ForEach(viewModel.outgoingInvites) { invite in
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(invite.to?.nickname ?? "Пользователь")
                                            .font(.subheadline.bold())
                                        if let to = invite.to {
                                            Text("@\(to.nickname)")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }

                                    Spacer()

                                    Text(invite.status.displayName)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)

                                    Button(action: {
                                        Task { await viewModel.cancelInvite(id: invite.id) }
                                    }) {
                                        Image(systemName: "xmark.circle")
                                            .foregroundStyle(.red)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    if viewModel.incomingInvites.isEmpty && viewModel.outgoingInvites.isEmpty {
                        Section {
                            EmptyStateView(
                                icon: "envelope.open",
                                title: "Нет приглашений",
                                subtitle: "Отправьте приглашение тренеру или ученику"
                            )
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Приглашения")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: { showSearchUser = true }) {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showSearchUser) {
            SearchUserView {
                Task { await viewModel.loadInvites() }
            }
        }
        .task {
            await viewModel.loadInvites()
        }
        .refreshable {
            await viewModel.loadInvites()
        }
        .alert("Ошибка", isPresented: $viewModel.showError) {
            Button("OK") { viewModel.showError = false }
        } message: {
            Text(viewModel.errorMessage ?? "Неизвестная ошибка")
        }
    }
}
