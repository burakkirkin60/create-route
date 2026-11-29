# API

The Create Route backend lives here as a Dart application. It uses Shelf for HTTP request handling and middleware.

## Requirements

- Dart SDK 3.9 or later.
- Network access to resolve the Shelf package the first time dependencies are installed.

## Run locally

From this directory:

```sh
dart pub get
dart run bin/server.dart
```

The starter server listens on `127.0.0.1:8080` by default and exposes `GET /health`, which returns a small JSON health response. Set `HOST` or `PORT` environment variables to change the bind address or port. Keep the default host on loopback for local development; configure network binding deliberately when testing from a device or deploying.

## Project conventions

- Keep API source under `bin/` for the executable entry point and add `lib/` modules when reusable server code is needed.
- Keep dependencies in `pubspec.yaml` and commit the generated `pubspec.lock` for this application.
- Add packages only for a concrete API need; document meaningful dependencies in the pull request.
- Keep database access, authentication, and business endpoints out of the starter health handler until their design is agreed.

## Secrets

Load credentials from local ignored environment files or an approved secrets manager. Commit sanitized `.env.example` templates only. Never commit real API keys, database passwords, signing material, or production credentials.
