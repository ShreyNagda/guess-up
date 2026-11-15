# Bujho

[![Flutter](https://img.shields.io/badge/Built%20with-Flutter-blue.svg)](https://flutter.dev/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE.md)

**Act, Hint, Laugh!**

Bujho is a mobile-based charades party game, designed especially for Indian youths and audiences. Put your phone on your forehead and guess the word based on your friends' clues!

## ✨ Features

- **Exciting Gameplay:** Guess words based on clues given by friends.
- **Tilt Controls:** Tilt down for correct answers, tilt up to pass.
- **Customizable Games:** Choose categories and set the timer duration (45s, 60s, 90s, 120s).
- **Firebase Integration:** Fetches categories and words from Cloud Firestore.
- **Offline Mode:** Play using locally stored words or words added in settings.
- **Custom Words:** Add your own words and phrases in the settings screen.
- **Theme Options:** Choose between Light, Dark, and System theme modes.
- **Sound Effects:** Audio cues for game start, correct answers, passes, and timer ending.
- **Cross-Platform:** Built with Flutter for Android and iOS (and potentially other platforms).

## 🚀 Getting Started

This project is a Flutter application.

1.  **Prerequisites:**

    - Ensure you have Flutter installed: [https://flutter.dev/docs/get-started/install](https://flutter.dev/docs/get-started/install)
    - A configured IDE (like VS Code or Android Studio) with Flutter/Dart plugins.
    - An emulator or physical device to run the app.
    - Firebase Project Setup:
      - Create a Firebase project.
      - Set up Cloud Firestore.
      - Add an Android and/or iOS app to your Firebase project.
      - Download `google-services.json` and place it in `android/app/`.
      - (For iOS) Download `GoogleService-Info.plist` and add it to your project via Xcode.
      - Enable Firestore database access.
      - Populate your Firestore 'categories' collection with documents containing 'name' (String), 'icon' (String - Emoji), and 'words' (Array of Strings) fields.

2.  **Clone the Repository:**

    ```bash
    git clone https://github.com/ShreyNagda/guess-up
    cd guess_up
    ```

3.  **Install Dependencies:**

    ```bash
    flutter pub get
    ```

4.  **Run the App:**
    ```bash
    flutter run
    ```

### 📱 Or, Install the APK (Android Only)

If you just want to test the game on an Android device without building it yourself:

1. Go to the Releases page for this repository.
2. Download the app-release.apk file from the latest release.
3. Transfer the file to your Android phone and install it. (You may need to enable "Install from unknown sources" in your phone's settings).

## 🎮 How to Play

1.  Launch the app.
2.  Tap the large Play button.
3.  Select categories you want to play with.
4.  Choose the time limit for each round.
5.  Tap "Start Guessing!".
6.  Place the phone flat, then put it on your forehead.
7.  After the countdown, guess the word based on your friends' clues.
8.  Tilt down 👇 for correct answers.
9.  Tilt up 👆 to pass.
10. Have fun until the timer runs out!

## 🔧 Project Structure

- `lib/`: Contains the core Dart code.
  - `main.dart`: App entry point.
  - `models/`: Data models (e.g., `Category`).
  - `screens/`: UI screens (Home, Game, Config, Result, Settings, etc.).
  - `services/`: Business logic and data handling (Audio, Category, Storage, Theme).
  - `theme/`: App theme definition.
  - `widgets/`: Reusable custom widgets (e.g., `TiltDetector`).
- `assets/`: Images, sounds, and local data files.
- `android/`, `ios/`, `web/`, `linux/`, `macos/`, `windows/`: Platform-specific code.

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## 📄 License

This project is licensed under the MIT License - see the [LICENSE.md](LICENSE.md) file for details.

## 🛠️ Build Release Process

### 📦 Automated Build and Release Scripts

To streamline the build process and ensure consistent versioning, this project includes automated scripts that:

1. Build the Android App Bundle (AAB) using Flutter
2. Automatically rename the AAB file to include version information
3. Copy the file to a user folder for tracking

### 📁 File Locations After Build

**Location 1: Flutter Default** (recommended for Play Console upload):
```
build/app/outputs/bundle/release/
├── bujho-2.1.1-11.aab  ← Renamed with version info
```

**Location 2: User Tracking Folder** (for archival and tracking):
```
C:\Users\<username>\guess_up_builds\bujho-2.1.1-11.aab
```

### 📂 Build Process Steps

**Step 1: Update Version Information**

Update your `pubspec.yaml` file:

```yaml
version: 2.1.1+11  # Increment both version and versionCode
```

**Step 2: Run the Build Script**

**For Windows Users:**
```cmd
build_release.bat
```

**For Unix/Linux/macOS Users:**
```bash
./build_release.sh
```

**Or use the Flutter command directly:**
```bash
flutter build appbundle release
```

**Step 3: Verify File Locations**

After building, verify the AAB files are in:
- Flutter default location: `build/app/outputs/bundle/release/bujho-{version}-{code}.aab`
- User tracking folder: `C:\Users\<username>\guess_up_builds\bujho-2.1.1-11.aab`

### 📄 Build Report

A build report is automatically generated in your user folder (`guess_up_builds/build_report_{version}_{code}.txt`) containing:
- Version information
- File locations
- Instructions for Play Console upload
- Next steps for the next release

### 📦 Example Build Process

**Scenario: Releasing version 2.1.1**

1. Update `pubspec.yaml`:
   ```yaml
   version: 2.1.1+11
   ```

2. Run the build script:
   ```cmd
   build_release.bat
   ```

3. Files created:
   - Flutter default: `build/app/outputs/bundle/release/bujho-2.1.1-11.aab`
   - User folder: `C:\Users\shrey\guess_up_builds\bujho-2.1.1-11.aab`
   - Report: `build_report_2.1.1_11.txt`

4. Upload to Play Console:
   - Version code: `11` (from `versionCode` in pubspec.yaml)
   - Release name: `2.1.1` (from `version` in pubspec.yaml)
   - File: `bujho-2.1.1-11.aab`

### 📝 Versioning Guidelines

**Follow these rules for versioning:**

- **versionCode** must always be a positive integer that increases with each release
- **version** follows semantic versioning (major.minor.patch)
- Both values must be updated before every release
- Never reuse version numbers

### 📋 Common Version Scenarios

| Scenario | Version | VersionCode | Notes |
|---------|---------|-------------|-------|
| Initial Release | 1.0.0 | +1 | First release |
| Patch Release | 1.0.1 | +2 | Bug fixes only |
| Feature Release | 1.1.0 | +3 | New features added |
| Major Rewrite | 2.0.0 | +4 | Major architecture changes |

### 🔄 Post-Release Steps

1. **Update changelog** with new features/fixes
2. **Tag the release** in version control (if using Git)
3. **Notify users** via app store or social media
4. **Monitor analytics** for any post-release issues
5. **Plan next release** with updated version numbers

### ⚠️ Common Issues

- **"AAB not found"**: Ensure you're running the build script from the project root
- **Permission errors**: Run the script with appropriate permissions
- **Version conflicts**: Always increment versionCode by at least 1 for each new build

### 📚 Resources

- [Flutter Documentation](https://flutter.dev/docs)
- [Google Play Console Guide](https://developer.android.com/studio/publish)
- [Firebase Documentation](https://firebase.google.com/docs)

---

## 📌 Summary

This project includes comprehensive build scripts that automate the Android App Bundle (AAB) creation process with version-aware renaming. The system ensures consistent versioning across both the Flutter build directory and a user folder for tracking, making releases more organized and professional.

Follow the workflow:
1. Update version in `pubspec.yaml`
2. Run build script
3. Verify files in both locations
4. Upload to Play Console with correct versionCode/version
5. Monitor and maintain

This system saves time, reduces errors, and provides clear documentation for every release step.