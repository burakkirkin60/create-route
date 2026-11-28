# Project Structure and Naming

Create Route is a monorepo: the Flutter mobile client and its backend live in this repository, with separate application roots and dependency manifests.

## Layout

```text
.
├── apps/
│   ├── api/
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

Flutter native platform folders (`android/` and `ios/`) are generated with the Flutter SDK after the team agrees on application identifiers. Backend runtime, package manager, and framework are not selected yet.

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

## Naming

- Use lowercase `snake_case` for directories, Dart filenames, and asset filenames.
- Use `UpperCamelCase` for Dart types.
- Use `lowerCamelCase` for variables, functions, and constants.
- Name Dart tests `<source_name>_test.dart` and mirror the source path.
- Follow the chosen backend language's standard naming rules inside `apps/api/`.

## Dependencies and configuration

- Keep Flutter/Dart dependencies in `apps/mobile/pubspec.yaml`; commit the generated `apps/mobile/pubspec.lock` for this application.
- Keep backend dependencies in the manifest for the backend runtime selected by the team. Do not create a backend manifest before that decision.
- Prefer the platform SDK and existing dependencies before adding a package. Add a package only for a concrete need and explain meaningful additions in the pull request.
- Keep local credentials in ignored environment or platform-local files. Commit sanitized `.env.example` templates only; never commit real API keys, signing keys, or production credentials.
- Shared formatting defaults belong in the root `.editorconfig`; Flutter analyzer rules belong in `apps/mobile/analysis_options.yaml`.
