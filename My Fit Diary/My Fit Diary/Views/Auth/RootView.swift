import SwiftUI

struct RootView: View {
    @Environment(AuthManager.self) private var authManager

    var body: some View {
        Group {
            if authManager.isAuthenticated {
                if let user = authManager.currentUser,
                   (user.firstName.isEmpty || user.lastName.isEmpty) {
                    ProfileSetupView()
                } else {
                    MainTabView()
                }
            } else {
                NavigationStack {
                    LoginView()
                }
            }
        }
        .task {
            if authManager.isAuthenticated {
                try? await authManager.loadCurrentUser()
            }
        }
    }
}
