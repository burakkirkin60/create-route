# Create Route

Create Route is a Flutter mobile application and a Dart API maintained in one repository.

## Repository structure

```text
.
├── apps/
│   ├── api/                    # Dart API using Shelf
│   │   ├── bin/server.dart
│   │   ├── analysis_options.yaml
│   │   └── pubspec.yaml
│   └── mobile/                 # Flutter application written in Dart
│       ├── lib/
│       │   ├── app/            # App shell and navigation
│       │   ├── core/           # Shared client concerns
│       │   └── features/       # Product feature modules
│       ├── test/
│       └── integration_test/
├── docs/
│   ├── architecture/
│   └── superpowers/
├── .editorconfig
└── .gitignore
```

See [Project structure and naming](docs/architecture/project-structure.md) for the conventions.

## Getting started

### Mobile app

1. Install the Flutter SDK and the Android and/or iOS toolchain you plan to use.
2. From the repository root, change to `apps/mobile`.
3. Run `flutter pub get`.
4. Generate the native platform folders after the team agrees on the Android application ID and iOS bundle identifier. See [mobile setup](apps/mobile/README.md).
5. Run `flutter run` with a connected device or emulator.

The Dart source and package manifest are included. Native `android/` and `ios/` project files are generated with the Flutter SDK after the application identifiers are decided.

### API

Install Dart SDK 3.9 or later. From the repository root:

```sh
cd apps/api
dart pub get
dart run bin/server.dart
```

The local server listens on `127.0.0.1:8080` by default. Its starter health endpoint is `GET /health`. See [API setup](apps/api/README.md) for host and port configuration.

## Configuration and secrets

Keep local credentials in ignored `.env` files or the relevant platform's local secret configuration. Commit only sanitized `.env.example` files. Never commit API keys, signing keys, or production credentials.

## Branch workflow

The shared branches are `main` and `develop`. Developers use `feature/dev1` through `feature/dev5`; shared work can use `feature/<short-description>`. The integration path is:

`feature/*` → `feature/integration` → `feature/testing` → `develop` → `main`

See [CONTRIBUTING.md](CONTRIBUTING.md) for pull request, review, and merge rules.
