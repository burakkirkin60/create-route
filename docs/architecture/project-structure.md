# Project Structure and Naming

Create Route is a monorepo: the Flutter mobile client and Dart API live in this repository, with separate application roots and dependency manifests.

## Layout

```text
.
├── apps/
│   ├── api/
│   │   ├── analysis_options.yaml
│   │   ├── bin/
│   │   │   └── server.dart
│   │   ├── pubspec.yaml
│   │   └── README.md
│   └── mobile/
│       ├── analysis_options.yaml
│       ├── integration_test/
│       │   └── README.md
│       ├── lib/
│       │   ├── app/
│       │   │   └── create_route_app.dart
│       │   ├── core/
│       │   │   └── README.md
│       │   ├── features/
│       │   │   └── README.md
│       │   └── main.dart
│       ├── pubspec.yaml
│       ├── README.md
│       └── test/
│           └── README.md
├── docs/
│   ├── architecture/
│   └── superpowers/
├── .editorconfig
├── .gitignore
├── CONTRIBUTING.md
└── README.md
```

Flutter native platform folders (`android/` and `ios/`) are generated with the Flutter SDK after the team agrees on application identifiers. The backend uses Dart with Shelf for HTTP handling; its database and deployment choices remain open.

## Mobile organization

- Keep app startup in `lib/main.dart`; it should delegate to the app shell.
- Put app-level composition and navigation under `lib/app/`.
- Put reusable client-wide concerns under `lib/core/` only when needed.
- Give each product capability its own folder under `lib/features/`.
- Keep feature-specific UI, models, and data access within that feature until they have a concrete reason to be shared.
- Put unit and widget tests under `test/`, mirroring the corresponding `lib/` path.
- Put device-level flow tests under `integration_test/`.
- Keep images, fonts, and other client assets under `assets/`, grouped by feature or asset type.

Do not add empty architecture layers to every feature. Add files and subfolders as the feature needs them.

## API organization

- Start the server from `apps/api/bin/server.dart`.
- Add reusable API code under `apps/api/lib/` when more than one entry point or feature needs it.
- Keep HTTP handling and middleware based on Shelf within the API application.
- Keep the API's package manifest, analyzer settings, and lockfile under `apps/api/`.

## Naming

- Use lowercase `snake_case` for directories, Dart filenames, and asset filenames.
- Use `UpperCamelCase` for Dart types.
- Use `lowerCamelCase` for variables, functions, and constants.
- Name Dart tests `<source_name>_test.dart` and mirror the source path.
- Use the same Dart naming rules in both `apps/mobile/` and `apps/api/`.

## Dependencies and configuration

- Keep Flutter/Dart dependencies in `apps/mobile/pubspec.yaml`; commit the generated `apps/mobile/pubspec.lock` for this application.
- Keep backend dependencies in `apps/api/pubspec.yaml`; commit the generated `apps/api/pubspec.lock` for this application.
- Prefer the platform SDK and existing dependencies before adding a package. Add a package only for a concrete need and explain meaningful additions in the pull request.
- Keep local credentials in ignored environment or platform-local files. Commit sanitized `.env.example` templates only; never commit real API keys, signing keys, or production credentials.
- Shared formatting defaults belong in the root `.editorconfig`; app-specific analyzer rules belong in each application's `analysis_options.yaml`.
