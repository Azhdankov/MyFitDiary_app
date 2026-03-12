import SwiftUI
import SwiftData
import UIKit

@main
struct MyFitDiaryApp: App {
    init() {
        let font = UIFont.systemFont(ofSize: 11, weight: .medium)
        UITabBarItem.appearance().setTitleTextAttributes([.font: font], for: .normal)
        UITabBarItem.appearance().setTitleTextAttributes([.font: font], for: .selected)
    }

    @State private var authManager = AuthManager()
    @State private var themeManager = ThemeManager()
    @State private var studentContext = StudentContext()

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            LocalExercise.self,
            LocalTemplate.self,
            LocalWorkout.self,
            PendingOperation.self,
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )
        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(authManager)
                .environment(themeManager)
                .environment(studentContext)
                .preferredColorScheme(themeManager.isDarkMode ? .dark : .light)
                .onAppear {
                    NetworkService.shared.configure(authManager: authManager)
                }
        }
        .modelContainer(sharedModelContainer)
    }
}
