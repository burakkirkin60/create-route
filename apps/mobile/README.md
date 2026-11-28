# Mobile App

This directory contains the Create Route Flutter client. The backend is maintained separately in `../api`.

## First-time setup

1. Install the Flutter SDK and the Android and/or iOS development tools you plan to use.
2. Agree on the final Android application ID and iOS bundle identifier with the team.
3. From this directory, generate the native platform projects:

   ```sh
   flutter create --platforms=android,ios --org com.yourcompany --project-name create_route .
   ```

   Replace `com.yourcompany` with the team's agreed reverse-domain identifier. Review generated changes and keep the existing app source and package configuration.
4. Fetch dependencies:

   ```sh
   flutter pub get
   ```

5. Start the app on a connected device or emulator:

   ```sh
   flutter run
   ```

## Dependency rules

- Flutter SDK and Flutter's test SDK are the only dependencies in the initial manifest.
- Add a package only when a specific app requirement needs it. Prefer `flutter pub add <package>` and review the package's maintenance, license, and platform support.
- Commit `pubspec.lock` so developers resolve the same package versions.
- Keep credentials out of `pubspec.yaml` and source code. Use local ignored configuration or the platform's secret management.

See [project structure conventions](../../docs/architecture/project-structure.md) for source layout and naming.
