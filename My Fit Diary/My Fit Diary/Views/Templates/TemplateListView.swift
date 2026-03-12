import SwiftUI

struct TemplateListView: View {
    @Environment(StudentContext.self) private var studentContext
    @State private var viewModel = TemplateListViewModel()
    @State private var showAddTemplate = false
    @State private var showCannotDeleteAlert = false

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.templates.isEmpty {
                LoadingView()
            } else if viewModel.templates.isEmpty {
                EmptyStateView(
                    icon: "list.bullet.rectangle",
                    title: "Нет шаблонов",
                    subtitle: studentContext.currentStudentId != nil
                        ? "У ученика пока нет шаблонов"
                        : "Создайте шаблон тренировки для быстрого добавления"
                )
            } else {
                List {
                    ForEach(viewModel.templates) { template in
                        NavigationLink(value: template.id) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(template.name)
                                    .font(.headline)

                                if !template.description.isEmpty {
                                    Text(template.description)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }

                                Text("\(template.exercises?.count ?? 0) упражнений")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .onDelete { indexSet in
                        guard studentContext.currentStudentId == nil else {
                            showCannotDeleteAlert = true
                            return
                        }
                        let templatesToDelete = indexSet.map { viewModel.templates[$0] }
                        for template in templatesToDelete {
                            Task { await viewModel.deleteTemplate(id: template.id) }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .contentMargins(.top, 8, for: .scrollContent)
                .contentMargins(.bottom, 80, for: .scrollContent)
            }
        }
        .navigationTitle("Шаблоны")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: String.self) { templateId in
            if let template = viewModel.templates.first(where: { $0.id == templateId }) {
                TemplateDetailView(
                    template: template,
                    studentId: studentContext.currentStudentId,
                    onUpdate: { Task { await viewModel.loadTemplates(studentId: studentContext.currentStudentId) } }
                )
            }
        }
        .sheet(isPresented: $showAddTemplate) {
            AddTemplateView(studentId: studentContext.currentStudentId) {
                Task { await viewModel.loadTemplates(studentId: studentContext.currentStudentId) }
            }
        }
        .task {
            await viewModel.loadTemplates(studentId: studentContext.currentStudentId)
        }
        .refreshable {
            await viewModel.loadTemplates(studentId: studentContext.currentStudentId)
        }
        .overlay(alignment: .bottomTrailing) {
            Button(action: { showAddTemplate = true }) {
                Image(systemName: "plus")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(Color.appAccent)
                    .clipShape(Circle())
                    .shadow(color: Color.appAccent.opacity(0.4), radius: 8, x: 0, y: 4)
            }
            .padding(.trailing, 20)
            .padding(.bottom, 20)
        }
        .alert("Ошибка", isPresented: $viewModel.showError) {
            Button("OK") { viewModel.showError = false }
        } message: {
            Text(viewModel.errorMessage ?? "Неизвестная ошибка")
        }
        .alert("Удаление невозможно", isPresented: $showCannotDeleteAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Вы не можете удалить шаблон ученика. Для удаления обратитесь к своему ученику.")
        }
    }
}
