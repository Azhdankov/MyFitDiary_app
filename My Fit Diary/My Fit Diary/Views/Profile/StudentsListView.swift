import SwiftUI

struct StudentsListView: View {
    @Environment(StudentContext.self) private var studentContext
    @State private var viewModel = InvitesViewModel()

    var body: some View {
        Group {
            if viewModel.isLoading {
                LoadingView()
            } else if viewModel.students.isEmpty {
                EmptyStateView(
                    icon: "person.3",
                    title: "Нет учеников",
                    subtitle: "Пригласите учеников через раздел приглашений"
                )
            } else {
                List {
                    ForEach(viewModel.students) { student in
                        if let studentUser = student.student {
                            // Use Button instead of NavigationLink:
                            // setting context triggers MainTabView.onChange → switches to Tab 0 (Планы)
                            Button {
                                studentContext.currentStudentId = student.studentId
                                studentContext.currentStudentName = studentUser.displayName
                                studentContext.selectedTab = 0
                            } label: {
                                HStack(spacing: 12) {
                                    AvatarView(
                                        initials: studentUser.initials,
                                        size: 40
                                    )

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(studentUser.displayName)
                                            .font(.subheadline.bold())

                                        Text("@\(studentUser.nickname)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 8)
                                .foregroundStyle(.primary)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Мои ученики")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.loadStudents()
        }
        .refreshable {
            await viewModel.loadStudents()
        }
        .alert("Ошибка", isPresented: $viewModel.showError) {
            Button("OK") { viewModel.showError = false }
        } message: {
            Text(viewModel.errorMessage ?? "Неизвестная ошибка")
        }
    }
}
