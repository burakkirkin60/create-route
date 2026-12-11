# Project Structure and Naming

Create Route is a monorepo: the Flutter mobile client, NestJS API, and MySQL local development configuration live in this repository, with separate application roots and dependency manifests. Shared coding and secret-handling guidance lives in `docs/engineering/`.

## Layout

```text
.
├── .github/
│   ├── workflows/
│   │   └── ci.yml
│   └── pull_request_template.md
├── apps/
│   ├── api/
│   │   ├── src/
│   │   │   ├── database/
│   │   │   │   ├── database.module.ts
│   │   │   │   └── database.service.ts
│   │   │   ├── places/
│   │   │   ├── routes/
│   │   │   │   ├── routes.controller.ts
│   │   │   │   ├── routes.module.ts
│   │   │   │   ├── routes.service.ts
│   │   │   │   └── routes.types.ts
│   │   │   ├── app.module.ts
│   │   │   ├── health.controller.ts
│   │   │   └── main.ts
│   │   ├── .env.example
│   │   ├── docker-compose.yml
│   │   ├── nest-cli.json
│   │   ├── package.json
│   │   ├── package-lock.json
│   │   ├── README.md
│   │   └── tsconfig.json
│   └── mobile/
│       ├── android/
│       ├── ios/
│       ├── assets/
│       ├── integration_test/
│       ├── lib/
│       │   ├── app/
│       │   │   ├── state/          (shared app state: RoutePlannerController)
│       │   │   ├── create_route_app.dart
│       │   │   └── route_planner_page.dart
│       │   ├── core/
│       │   │   └── config/
│       │   ├── features/
│       │   │   ├── city_selection/
│       │   │   ├── info_bar/
│       │   │   ├── map/
│       │   │   ├── places/
│       │   │   ├── recommendations/
│       │   │   ├── routing/
│       │   │   └── splash/
│       │   └── main.dart
│       ├── test/
│       │   ├── app/
│       │   └── features/   (mirrors lib/features)
│       ├── analysis_options.yaml
│       ├── env.example.json
│       ├── pubspec.yaml
│       ├── pubspec.lock
│       └── README.md
├── docs/
│   ├── architecture/
│   ├── engineering/
│   └── superpowers/
├── .editorconfig
├── .gitignore
├── CONTRIBUTING.md
└── README.md
```

Flutter native platform folders (`android/` and `ios/`) are committed, so a fresh clone does not need `flutter create`. The backend uses NestJS and TypeScript; MySQL is the selected database. The API currently has a database-backed health endpoint and the `POST /routes/calculate` route endpoint (Mapbox Directions), and the `/places/*` endpoints (Geoapify).

## Mobile organization

- Keep app startup in `lib/main.dart`; it should delegate to the app shell.
- Put app-level composition and navigation under `lib/app/`.
- Keep state shared across screens in `lib/app/state/` as a `ChangeNotifier` controller exposed through an `InheritedNotifier` scope (`RoutePlannerScope.of` / `.read`). Features stay independent of each other; the app layer connects them.
- Put reusable client-wide concerns under `lib/core/` only when needed.
- Give each product capability its own folder under `lib/features/`.
- Keep feature-specific UI, models, and data access within that feature until they have a concrete reason to be shared.
- Put unit and widget tests under `test/`, mirroring the corresponding `lib/` path.
- Put device-level flow tests under `integration_test/`.
- Keep images, fonts, and other client assets under `assets/`, grouped by feature or asset type.

Do not add empty architecture layers to every feature. Add files and subfolders as the feature needs them.

## API organization

- Bootstrap the NestJS application from `apps/api/src/main.ts`.
- Keep root application wiring in `src/app.module.ts`.
- Add each API capability under a feature directory in `src/`, with its controller, service, and module where needed.
- Keep the MySQL connection in `src/database/`. The starter uses `mysql2` directly for a connection check; ORM, migrations, and the product schema remain to be agreed.
- Keep the API manifest, Nest CLI and TypeScript configuration, local Compose file, and lockfile under `apps/api/`.

## Naming

- Use lowercase `snake_case` for Flutter directories, Dart filenames, and asset filenames.
- Use `UpperCamelCase` for Dart types and `lowerCamelCase` for Dart variables, functions, and constants.
- Name Dart tests `<source_name>_test.dart` and mirror the source path.
- Use kebab-case for TypeScript filenames and Nest feature directories.
- Use `PascalCase` for TypeScript classes and `camelCase` for variables, functions, and methods.
- Name TypeScript unit tests `<source_name>.spec.ts` and mirror the source path.

## Dependencies and configuration

- Keep Flutter/Dart dependencies in `apps/mobile/pubspec.yaml`; commit the generated `apps/mobile/pubspec.lock`.
- Keep NestJS and database-driver dependencies in `apps/api/package.json`; commit the generated `apps/api/package-lock.json`.
- Prefer the platform SDK and existing dependencies before adding a package. Add a package only for a concrete need and explain meaningful additions in the pull request.
- Copy `apps/api/.env.example` to the ignored `apps/api/.env` for local database settings and the server-side `MAPBOX_ACCESS_TOKEN`. For the mobile app, copy `apps/mobile/env.example.json` to the ignored `.env.json` (public Mapbox token). Commit sanitized example files only.
- Keep real credentials in an approved secret store. Never commit real API keys, database passwords, signing keys, or production credentials.
- Shared formatting defaults belong in the root `.editorconfig`; app-specific configuration belongs with each application.
