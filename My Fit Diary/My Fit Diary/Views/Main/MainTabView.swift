import SwiftUI

struct MainTabView: View {
    @Environment(StudentContext.self) private var studentContext
    @State private var calendarNavPath = NavigationPath()
    @State private var profileNavPath = NavigationPath()
    @State private var suppressNavReset = false

    var body: some View {
        VStack(spacing: 0) {
            // Student context banner — appears instantly with the tab switch (no transition animation)
            if let name = studentContext.currentStudentName {
                HStack(spacing: 12) {
                    Image(systemName: "person.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.white)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Режим просмотра ученика")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.8))
                        Text(name)
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                    }

                    Spacer()

                    Button(action: {
                        suppressNavReset = true
                        studentContext.currentStudentId = nil
                        studentContext.currentStudentName = nil
                        if profileNavPath.isEmpty {
                            profileNavPath.append(ProfileRoute.studentsList)
                        }
                        studentContext.selectedTab = 4
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "xmark.circle.fill")
                            Text("Выйти")
                                .font(.caption.bold())
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.white.opacity(0.2))
                        .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.appAccent)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }

            TabView(selection: Binding(
                get: { studentContext.selectedTab },
                set: { studentContext.selectedTab = $0 }
            )) {
                NavigationStack(path: $calendarNavPath) {
                    CalendarView()
                        .id(studentContext.currentStudentId ?? "self")
                }
                .tabItem {
                    Label("Планы", systemImage: "calendar")
                }
                .tag(0)

                NavigationStack {
                    ExerciseListView()
                }
                .tabItem {
                    Label("Упражнения", systemImage: "dumbbell")
                }
                .tag(1)

                NavigationStack {
                    TemplateListView()
                }
                .tabItem {
                    Label("Шаблоны", systemImage: "list.bullet")
                }
                .tag(2)

                NavigationStack {
                    HistoryView()
                }
                .tabItem {
                    Label("История", systemImage: "clock.arrow.circlepath")
                }
                .tag(3)

                // Tab 4: path-controlled NavigationStack.
                NavigationStack(path: $profileNavPath) {
                    ProfileView()
                }
                .tabItem {
                    Label("Профиль", systemImage: "person")
                }
                .tag(4)
            }
            .onChange(of: studentContext.currentStudentId) { _, _ in
                // Reset calendar navigation stack when student context changes
                calendarNavPath = NavigationPath()
            }
            .onChange(of: studentContext.selectedTab) { _, newTab in
                guard newTab == 4 else { return }
                if suppressNavReset {
                    suppressNavReset = false
                    return
                }
                if studentContext.currentStudentId != nil {
                    studentContext.currentStudentId = nil
                    studentContext.currentStudentName = nil
                    if profileNavPath.isEmpty {
                        profileNavPath.append(ProfileRoute.studentsList)
                    }
                } else {
                    profileNavPath = NavigationPath()
                }
            }
        }
    }
}

enum ProfileRoute: Hashable {
    case studentsList
}
