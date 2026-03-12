# My Fit Diary - iOS App

iOS client for the My Fit Diary fitness tracking application.

## Requirements

- Xcode 15+
- iOS 17.0+
- Swift 5.9+

## Setup

### 1. Create Xcode Project

1. Open Xcode
2. File > New > Project
3. Choose "App" under iOS
4. Set:
   - Product Name: `MyFitDiary`
   - Organization Identifier: `com.yourname`
   - Interface: SwiftUI
   - Language: Swift
   - Uncheck "Include Tests"
5. Save to the `app_swift/` directory

### 2. Add Source Files

1. In Xcode, right-click the `MyFitDiary` group
2. Choose "Add Files to MyFitDiary..."
3. Select all folders from the `MyFitDiary/` directory:
   - `App/`
   - `Config/`
   - `Managers/`
   - `Models/`
   - `Views/`
   - `ViewModels/`
4. Make sure "Create groups" is selected
5. Click "Add"
6. Delete the auto-generated `ContentView.swift` and `MyFitDiaryApp.swift` (the real ones are in the project)

### 3. Configure API URL

The app connects to `http://localhost:3000` by default.

To change the API URL:

**Option A**: Edit `Config/Config.swift` and change the `baseURL` value

**Option B**: Set environment variable in Xcode scheme:
1. Product > Scheme > Edit Scheme
2. Run > Arguments > Environment Variables
3. Add `API_BASE_URL` = `http://your-api-url`

### 4. Allow Local Networking (Development)

The `Info.plist` already includes `NSAppTransportSecurity` with `NSAllowsArbitraryLoads = true` for development. Remove this for production builds.

## Architecture

### Project Structure

```
MyFitDiary/
  App/
    MyFitDiaryApp.swift          # App entry point
  Config/
    Config.swift                  # API URL, keys
    ColorExtensions.swift         # Color theme
  Managers/
    AuthManager.swift             # Authentication state & API
    ThemeManager.swift            # Dark/light theme
    NetworkService.swift          # HTTP client with retry logic
  Models/
    APIModels.swift               # All Codable API models
  ViewModels/
    CalendarViewModel.swift       # Calendar & workouts
    WorkoutDetailViewModel.swift  # Workout detail
    ExerciseListViewModel.swift   # Exercises CRUD
    TemplateListViewModel.swift   # Templates CRUD
    HistoryViewModel.swift        # Workout history
    ProfileViewModel.swift        # Profile management
    InvitesViewModel.swift        # Invites & students
  Views/
    Auth/
      RootView.swift              # Auth routing
      LoginView.swift             # Login
      RegisterView.swift          # Registration
      EmailVerificationView.swift # Email verification
      ProfileSetupView.swift      # Initial profile setup
    Main/
      MainTabView.swift           # Tab navigation
    Calendar/
      CalendarView.swift          # Monthly calendar
      WorkoutDetailView.swift     # Workout details
      AddWorkoutView.swift        # Create workout
      EditWorkoutView.swift       # Edit workout
    Exercises/
      ExerciseListView.swift      # Exercise list
      AddExerciseView.swift       # Create exercise
    Templates/
      TemplateListView.swift      # Template list
      TemplateDetailView.swift    # Template details
      AddTemplateView.swift       # Create template
      EditTemplateView.swift      # Edit template
    History/
      HistoryView.swift           # Completed workouts
      HistoryDetailView.swift     # History detail
    Profile/
      ProfileView.swift           # User profile
      EditProfileView.swift       # Edit profile
      RolesView.swift             # Role management
      InvitesView.swift           # Invitations
      SearchUserView.swift        # Search users
      StudentsListView.swift      # Trainer's students
      StudentWorkoutsView.swift   # Student's workouts
      SettingsView.swift          # App settings
    Shared/
      ErrorModal.swift            # Error modal
      LoadingView.swift           # Loading indicator
      EmptyStateView.swift        # Empty state
      ThemedButton.swift          # Styled buttons
      AvatarView.swift            # User avatar
```

### Key Patterns

- **@Observable macro** (iOS 17+) for state management
- **NavigationStack** with value-based navigation
- **async/await** for all network calls
- **Environment** for dependency injection (AuthManager, ThemeManager)
- **NetworkService** with automatic retry (3 attempts, exponential backoff) and JWT refresh

### Features

- User authentication (login, register, email verification)
- Monthly calendar with workout markers
- Exercise library (CRUD)
- Workout templates
- Workout planning, tracking, and history
- Trainer-student relationships
- Pending workout changes from trainer (accept/reject)
- Comments on workouts
- Dark/light theme toggle
- Russian localization

## No External Dependencies

This project uses only Apple frameworks:
- SwiftUI
- Foundation
- URLSession for networking
- UserDefaults for token storage
