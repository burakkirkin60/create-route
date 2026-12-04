# Create Route Project Structure — Design

## Intent

Create a small, predictable monorepo layout for the Create Route mobile app, backend, and database configuration. The mobile client uses Flutter and Dart. The backend uses NestJS and TypeScript. MySQL is the selected database.

## Goals

- Keep mobile and backend code isolated under separate application roots.
- Give Flutter code a feature-oriented structure that remains simple as the app grows.
- Define shared repository configuration and naming conventions.
- Provide a minimal NestJS API connected to a local MySQL instance.
- Make the layout understandable to Dev1–Dev5 and usable in pull requests.

## Non-goals

- Implement product features, authentication, production deployment, or a product database schema.
- Choose an ORM or add migrations before the data model and persistence approach are agreed.
- Add a shared cross-application package before there is a concrete need.

## Constraints

- All project documentation and GitHub files are written in English.
- The Flutter mobile app, NestJS API, and local database setup are maintained in this same repository.
- Keep framework-specific files inside the application that uses them.
- Use a local ignored environment file for development credentials; commit sanitized examples only.
- Follow the current devN → develop → main integration guidance. Members with Write access may push directly to any branch; pull requests and reviews are optional.

## Approaches

1. **Monorepo with Flutter/Dart, NestJS/TypeScript, and MySQL (chosen).** Keeps both deployable applications together while isolating their tooling. The API uses the `mysql2` driver for a minimal connection and health check; ORM and schema choices can be made when product data requirements are known.
2. **NestJS with TypeORM from the outset.** Uses a common NestJS database integration, but would select an ORM and invite schema/migration conventions before the team has agreed on the data model.
3. **Documentation-only stack update.** Would leave the current Dart/Shelf server in place and contradict the selected backend, so it is rejected.

The first approach matches the requested stack and avoids adding an ORM before it is needed.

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
│   │   ├── android/            # Generated after application IDs are agreed
│   │   ├── ios/                # Generated after application IDs are agreed
│   │   ├── pubspec.yaml
│   │   ├── pubspec.lock
│   │   └── analysis_options.yaml
│   └── api/                    # NestJS project root
│       ├── src/
│       │   ├── database/       # MySQL driver and connection health check
│       │   ├── app.module.ts
│       │   ├── health.controller.ts
│       │   └── main.ts
│       ├── .env.example
│       ├── docker-compose.yml  # Local MySQL service
│       ├── package.json
│       ├── package-lock.json
│       ├── nest-cli.json
│       └── tsconfig.json
├── docs/
│   └── architecture/
├── .editorconfig
├── .gitignore
└── README.md
```

Do not create empty Clean Architecture layers for every feature. Keep API calls behind the mobile app's network/client layer; server implementation stays under `apps/api`.

## Shared files and naming

- Root `.editorconfig`: UTF-8, LF endings, final newline, and consistent indentation.
- Root `.gitignore`: ignore generated Flutter/Dart, Node.js, platform, build, and local-secret files; preserve lockfiles.
- Keep each application's dependencies and lockfile in that application's root.
- Use lowercase snake_case for directories, Dart filenames, and asset filenames.
- Use UpperCamelCase for Dart types and lowerCamelCase for Dart variables, functions, and constants.
- Use kebab-case for TypeScript filenames and Nest feature directories.
- Use PascalCase for TypeScript classes and camelCase for variables, functions, and methods.
- Name Dart tests `<source_name>_test.dart`; name TypeScript unit tests `<source_name>.spec.ts`.
- Keep local MySQL credentials in ignored `apps/api/.env`; never commit real credentials.

## Open decisions

The product database schema, ORM/migration strategy, authentication approach, API contracts, map/routing/places providers, and deployment target remain open. The API currently contains only a database-backed health endpoint. Add product routes after their requirements are agreed.
