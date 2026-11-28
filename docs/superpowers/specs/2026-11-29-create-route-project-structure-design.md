# Create Route Project Structure — Design

## Intent

Create a small, predictable monorepo layout for the Create Route mobile app and its backend. The mobile client uses Flutter. The backend source belongs in this same repository as a separate application.

## Goals

- Keep mobile and backend code isolated under separate application roots.
- Give Flutter code a feature-oriented structure that remains simple as the app grows.
- Define shared repository configuration and naming conventions.
- Make the layout understandable to Dev1–Dev5 and usable in pull requests.

## Non-goals

- Implement product features, API endpoints, database schemas, or deployment.
- Choose a backend language, framework, or database; those choices are not specified yet.
- Add a shared cross-language package before there is a concrete need.

## Constraints

- All project documentation and GitHub files are written in English.
- The Flutter app is a mobile client. Its backend is maintained in this same repository.
- Keep framework-specific files inside the application that uses them.
- Follow the existing feature/devN → feature/integration → feature/testing → develop → main contribution flow.

## Approaches

1. **Monorepo with apps/mobile and apps/api (chosen).** Keeps the two deployable applications together while isolating their dependencies and tooling. A root README and editor settings provide shared guidance.
2. **Flutter app at the repository root with a sibling backend/ folder.** Slightly shorter paths initially, but the Flutter project and repository-level files compete for the root and make a later second app harder to organize.
3. **Mix server and client code under one source tree.** Rejected because the applications have different runtimes, dependencies, and release lifecycles.

The first approach fits the requested one-repository setup without adding a workspace manager or cross-language package.

## Proposed layout

```text
.
├── apps/
│   ├── mobile/                 # Flutter project root
│   │   ├── lib/
│   │   │   ├── main.dart
│   │   │   ├── app/            # App shell and navigation
│   │   │   ├── core/           # Shared client concerns, added as needed
│   │   │   └── features/       # One folder per product feature
│   │   ├── assets/
│   │   ├── test/
│   │   ├── integration_test/
│   │   ├── android/
│   │   ├── ios/
│   │   ├── pubspec.yaml
│   │   ├── pubspec.lock
│   │   └── analysis_options.yaml
│   └── api/                    # Backend project root; runtime TBD
│       └── README.md           # Backend setup and conventions once selected
├── docs/
│   └── architecture/           # Architecture decisions and API contracts
├── .editorconfig
├── .gitignore
└── README.md                   # Monorepo setup and app entry points
```

Do not create empty Clean Architecture layers for every feature. Add feature-specific files and subfolders when the feature needs them. Keep API calls behind the mobile app's network/client layer; the server implementation stays under apps/api.

## Shared files and naming

- Root .editorconfig: UTF-8, LF endings, final newline, and consistent indentation.
- Root .gitignore: ignore generated Flutter, platform, build, and local-secret files; preserve lockfiles.
- apps/mobile/analysis_options.yaml: Dart analyzer/lint settings for the Flutter app.
- apps/mobile/pubspec.yaml and pubspec.lock: Flutter package metadata and resolved dependencies.
- Use lowercase snake_case for directories, Dart filenames, and asset filenames.
- Use UpperCamelCase for Dart types and lowerCamelCase for variables, functions, and constants.
- Name Dart tests <source_name>_test.dart and mirror the source feature path under test/.
- Backend files follow the selected language's standard naming rules.

## Open decision

The backend runtime, package manager, and test tooling remain open. Once Dev1–Dev4 and Dev5 agree on that stack, add its manifests and commands only under apps/api.