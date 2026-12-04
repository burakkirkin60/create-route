# Coding Standards and Dependency Management

These standards apply to the Flutter/Dart mobile app and the NestJS/TypeScript API.

## Formatting and naming

- Use the root `.editorconfig` defaults: UTF-8, LF line endings, a final newline, and two-space indentation for application code and configuration.
- Format Dart code with the official formatter: run `dart format .` from `apps/mobile`.
- Use `snake_case` for Dart filenames, directories, and assets; `UpperCamelCase` for types; and `lowerCamelCase` for variables, methods, and constants.
- Use kebab-case for TypeScript filenames and NestJS module directories; `PascalCase` for classes; and `camelCase` for variables, methods, and properties.
- Keep TypeScript consistent with the existing project style: two-space indentation, single quotes, and semicolons.
- Prefer clear names and small functions. Add comments for non-obvious intent.

## Analysis and build checks

- Run `flutter analyze` and `flutter test` from `apps/mobile` for mobile changes.
- Run `npm run build` from `apps/api` for API changes.
- GitHub Actions (`.github/workflows/ci.yml`) runs the same checks on every push and pull request: `npm run build` for the API, and `flutter analyze --no-fatal-infos` plus `flutter test` for mobile. CI reports problems but does not block pushes; fix a red run on your branch.
- Dart lint rules live in `apps/mobile/analysis_options.yaml` (currently `avoid_print` and `prefer_single_quotes`). The API package does not define a lint or format script yet; follow the TypeScript style above and record any manual checks in the pull request until one is added.

## Project organization

- Keep Flutter app startup in `apps/mobile/lib/main.dart`; place app composition under `lib/app/`, shared client code under `lib/core/`, and product screens and logic under `lib/features/`.
- Keep NestJS bootstrap and root wiring in `apps/api/src/main.ts` and `src/app.module.ts`. Put database access under `src/database/`; add each API capability under `src/<module>/` (for example `src/routes/`).
- Mirror source paths for Dart tests in `apps/mobile/test/`. Put device-level tests in `apps/mobile/integration_test/`.
- Keep each concern in the application where it belongs. Do not add abstraction layers before there is a concrete need.

## Dependencies

- Manage Flutter dependencies in `apps/mobile/pubspec.yaml` with Flutter's `pub` tooling. Run `flutter pub get` after manifest changes and commit the resulting `pubspec.lock`.
- Manage API dependencies in `apps/api/package.json` with npm. Update the manifest and `package-lock.json` together; use `npm ci` for reproducible installs.
- Add a package only for a concrete requirement. Check its maintenance, license, platform support, and security advisories before adopting it.
- Do not edit lockfiles by hand. Describe meaningful dependency changes in the pull request.

See [Project Structure and Naming](../architecture/project-structure.md) for the repository layout.
