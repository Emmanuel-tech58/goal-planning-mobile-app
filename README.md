# Goals Tracker

A beautiful, modern Flutter app to help you track your goals, create actionable plans, and stay on top of your progress with reminders and notifications.

## Features

- 🎯 **Goal Management**: Create, edit, and delete goals with details like target values, categories, and deadlines
- 📊 **Progress Tracking**: Visual progress indicators show how close you are to achieving each goal
- 📝 **Plans & Tasks**: Break down goals into actionable plans and individual tasks
- 📅 **Reminders**: Local notifications keep you on track
- 🎨 **Themes**: Light and dark mode support
- 🏷️ **Categories**: Organize goals by category (Personal, Health, Career, etc.)
- 💾 **Local Storage**: All data stored locally on your device

## Tech Stack

- **Framework**: Flutter
- **State Management**: Flutter Riverpod
- **Local Database**: sqflite (SQLite)
- **Notifications**: flutter_local_notifications
- **Background Tasks**: workmanager
- **Date/Time**: intl, timezone, flutter_timezone
- **Unique IDs**: uuid

## Setup Instructions

### Prerequisites

- Flutter SDK (^3.8.0)
- Dart SDK
- A code editor (VS Code, Android Studio, etc.)
- An emulator or physical device for testing

### Installation Steps

1. **Clone or download the project**
   ```bash
   cd goals-tracker
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the app**
   ```bash
   flutter run
   ```

## Project Structure

```
lib/
├── core/
│   ├── database/          # Database helper and schema
│   ├── providers/         # Theme, notification settings providers
│   ├── services/          # Notification service, background tasks
│   └── theme/             # App theme definitions
├── features/
│   └── goals/
│       ├── data/
│       │   ├── models/    # Goal, Plan, Task, PeriodType models
│       │   └── repositories/ # Goal repository
│       └── presentation/
│           ├── providers/ # Goals provider
│           └── screens/   # Home, Goal Detail, Settings, Plan Tasks screens
└── main.dart              # App entry point
```

## License

This project is for personal use. Feel free to modify and use it as you see fit!
