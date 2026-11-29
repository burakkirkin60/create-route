# Create Route

Create Route is a Flutter mobile application for planning road trips between cities in Türkiye. The planned experience lets users choose an origin and destination, view the route on a map, discover historic and tourist places near the route, and add one place as a waypoint while seeing the updated driving time and distance.

The repository also contains a small Dart API starter. The map, routing, and places providers are still under review; no third-party provider keys are required by the current starter.

## Repository structure

```text
.
├── apps/
│   ├── mobile/                 # Flutter mobile app written in Dart
│   │   ├── assets/
│   │   ├── lib/
│   │   │   ├── app/
│   │   │   ├── core/
│   │   │   └── features/
│   │   ├── test/
│   │   └── integration_test/
│   └── api/                    # Dart API starter using Shelf
│       └── bin/server.dart
├── docs/
│   └── architecture/
│       └── project-structure.md
├── .github/
│   └── pull_request_template.md
├── .gitignore
├── .editorconfig
├── CONTRIBUTING.md
└── README.md
```

See [Project Structure and Naming](docs/architecture/project-structure.md) for the full layout and conventions.

## Prerequisites

- Git
- Flutter SDK on the stable channel. The mobile package requires Dart SDK `>=3.3.0 <4.0.0`.
- Dart SDK `>=3.9.0` to run the API package.
- Android Studio and Android SDK/emulator for Android development.
- macOS and Xcode for iOS development.

Install Flutter using the [official Flutter guide](https://docs.flutter.dev/install). See the official [Android setup](https://docs.flutter.dev/platform-integration/android/setup) or [iOS setup](https://docs.flutter.dev/platform-integration/ios/setup) for the platform you plan to target. The Flutter SDK includes Dart; check the Dart version used by your command line before running the API.

Verify the tools:

```sh
git --version
flutter --version
dart --version
flutter doctor
```

## Get the code

```sh
git clone https://github.com/Cerciuss/create-route.git
cd create-route
git switch develop
```

Developers should create or switch to their assigned feature branch from `develop`. For shared work, use a descriptive `feature/<short-description>` branch. See [Contributing](CONTRIBUTING.md) for the branch workflow, pull request, review, and merge rules.

## Run the mobile app

The Flutter package is in `apps/mobile`. Android and iOS native project folders are not committed yet; the team must agree on the application identifiers before generating them. Follow the [mobile setup guide](apps/mobile/README.md) for first-time platform setup.

From the repository root:

```sh
cd apps/mobile
flutter pub get
flutter run
```

Run `flutter run` with a connected device or emulator after the native platform setup is complete.

## Run the Dart API

The API package uses Shelf and currently provides a starter health endpoint. From the repository root:

```sh
cd apps/api
dart pub get
dart run bin/server.dart
```

The server listens on `127.0.0.1:8080` by default. Check it at:

```text
http://127.0.0.1:8080/health
```

Optional non-secret settings:

- `HOST`: bind address; defaults to `127.0.0.1`.
- `PORT`: port number; defaults to `8080`.

For PowerShell:

```powershell
$env:HOST = "127.0.0.1"
$env:PORT = "8080"
dart run bin/server.dart
```

For macOS/Linux shells:

```sh
HOST=127.0.0.1 PORT=8080 dart run bin/server.dart
```

See the [API setup guide](apps/api/README.md) for more details.

## Configuration and secrets

The current starter does not need third-party API keys. The provider selection for maps, route calculation, and places is still pending team/Product Owner decisions, so provider-specific environment variable names have not been defined.

The API's `HOST` and `PORT` settings are optional and are not secrets. Keep future credentials in local or platform-approved secret storage. The repository's `.gitignore` excludes local `.env` files and allows sanitized `.env.example` templates. Never commit real API keys, signing keys, or production credentials, and never add them to this README.

## Dependencies

- Mobile dependencies are managed in `apps/mobile/pubspec.yaml` with Flutter's `pub` tooling.
- API dependencies are managed in `apps/api/pubspec.yaml` with Dart's `pub` tooling.
- Add packages only for a concrete requirement, review their platform support and license, and keep each application's `pubspec.lock` committed for consistent installs.

## Project documentation

- [Mobile setup](apps/mobile/README.md)
- [API setup](apps/api/README.md)
- [Project structure and naming](docs/architecture/project-structure.md)
- [Contributing, branches, pull requests, and merges](CONTRIBUTING.md)
- [Pull request template](.github/pull_request_template.md)
