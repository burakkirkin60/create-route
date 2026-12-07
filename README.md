# Create Route

Create Route is a Flutter mobile application for planning road trips between cities in Türkiye. Users can choose an origin and destination, view the route on a map, discover historic and tourist places along the route, and add one place as a waypoint while seeing the updated driving time and distance.

The repository contains the Flutter mobile client, a NestJS API written in TypeScript, and a MySQL database for application data. Mapbox is used for maps and routing, and Geoapify (with Wikipedia/Wikimedia enrichment) for places; provider API keys stay on each developer's machine and are never committed.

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
│   └── api/                    # NestJS API written in TypeScript
│       ├── src/
│       │   ├── database/
│       │   ├── routes/
│       │   ├── app.module.ts
│       │   ├── health.controller.ts
│       │   └── main.ts
│       ├── .env.example
│       ├── docker-compose.yml  # Local MySQL
│       └── package.json
├── docs/
│   ├── architecture/
│   │   ├── map-service-selection.md
│   │   ├── project-structure.md
│   │   └── routing-service-selection.md
│   └── engineering/
│       ├── coding-standards.md
│       └── secrets-management.md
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
- Node.js on an active LTS release and npm for the NestJS API. See the [NestJS prerequisites](https://docs.nestjs.com/first-steps#prerequisites).
- Docker Desktop or Docker Engine with Compose for the local MySQL database.
- Android Studio and Android SDK/emulator for Android development.
- macOS and Xcode for iOS development.

Install Flutter using the [official Flutter guide](https://docs.flutter.dev/install). See the official [Android setup](https://docs.flutter.dev/platform-integration/android/setup) or [iOS setup](https://docs.flutter.dev/platform-integration/ios/setup) for the platform you plan to target.

Verify the tools:

```sh
git --version
flutter --version
dart --version
node --version
npm --version
docker compose version
flutter doctor
```

## Get the code

```sh
git clone https://github.com/Cerciuss/create-route.git
cd create-route
git switch dev1 # Replace with your assigned branch: dev1, dev2, dev3, dev4, or dev5
```

Team members with GitHub `Write` access can pull and push to every branch, including `main` and `develop`. Use your assigned `devN` branch for day-to-day work and coordinate before changing a shared branch. The recommended integration flow is `devN` → `develop` → `main`. Direct pushes are allowed; pull requests and reviews are optional team practices. The current workflow does not use `feature/*` branches. GitHub branch protection is not enabled (private repo on the free plan), so the team agrees not to force-push or delete `main` and `develop`. See [Contributing](CONTRIBUTING.md) for details.

## Run the mobile app

The Flutter package is in `apps/mobile`. The Android and iOS native project folders are committed (application ID `com.createroute.create_route` on Android, bundle ID `com.createroute.createRoute` on iOS), so you do not need to generate them. The team uses Flutter 3.50.1. Follow the [mobile setup guide](apps/mobile/README.md) for the Flutter version, the Mapbox token, and the run command; the map screen needs a token passed with `--dart-define-from-file=.env.json`.

From the repository root:

```sh
cd apps/mobile
flutter pub get
flutter run
```

Run `flutter run` with a connected device or emulator after the native platform setup is complete.

## Run the API and MySQL

The API is in `apps/api`. It connects to MySQL using the local settings in `apps/api/.env`. From the repository root:

```powershell
cd apps/api
Copy-Item .env.example .env
docker compose up -d mysql
npm ci
npm run start:dev
```

On macOS/Linux, use `cp .env.example .env` instead of `Copy-Item`. Wait until `docker compose ps` reports the MySQL service as healthy before starting the API.

The API listens at `http://127.0.0.1:3000`; check its database-backed health endpoint at `http://127.0.0.1:3000/health`. The committed sample database credentials are for local development only. Change them in your ignored `.env` file for your machine; never use them in a shared or production environment.

See the [API setup guide](apps/api/README.md) for more details.

## Configuration and secrets

Map and routing both use Mapbox, with separate tokens in separate places:

- **Mobile map:** the app reads a public access token (`ACCESS_TOKEN`, starts with `pk.`) from the ignored `apps/mobile/.env.json` at build time; see the [mobile setup guide](apps/mobile/README.md#mapbox-setup).
- **Routing (API):** the API reads `MAPBOX_ACCESS_TOKEN` from the ignored `apps/api/.env` and calls the Mapbox Directions API on the server, so this token never ships in the app. Without it, `POST /routes/calculate` returns HTTP 503.

Places come from Geoapify through the API; the mobile app needs no Geoapify key. The API's `apps/api/.env.example` contains placeholders for local MySQL and server settings and leaves `MAPBOX_ACCESS_TOKEN`, `GEOAPIFY_API_KEY` and `WIKIMEDIA_CONTACT` empty. The API creates an `api_usage` table on startup to keep the daily Geoapify request budget across restarts. Copy it to `apps/api/.env` and fill in your own values; the repository ignores local `.env` files and allows sanitized `.env.example` templates.

Use an approved secret store for shared or production credentials. Never commit real API keys, database passwords, signing keys, or production credentials.

## Dependencies

- Mobile dependencies are managed in `apps/mobile/pubspec.yaml` with Flutter's `pub` tooling. Commit `pubspec.lock`.
- API dependencies are managed in `apps/api/package.json` with npm. Commit the generated `apps/api/package-lock.json`.
- Add packages only for a concrete requirement, review their platform support and license, and describe meaningful additions in the pull request.

## Project documentation

- [Mobile setup](apps/mobile/README.md)
- [API and MySQL setup](apps/api/README.md)
- [Project structure and naming](docs/architecture/project-structure.md)
- [Map service selection](docs/architecture/map-service-selection.md)
- [Routing service selection](docs/architecture/routing-service-selection.md)
- [Places service selection](docs/architecture/places-service-selection.md)
- [Places integration](docs/architecture/places-integration.md)
- [Coding standards and dependency management](docs/engineering/coding-standards.md)
- [Secrets management](docs/engineering/secrets-management.md)
- [Contributing, branches, pull requests, and merges](CONTRIBUTING.md)
- [Pull request template](.github/pull_request_template.md)
