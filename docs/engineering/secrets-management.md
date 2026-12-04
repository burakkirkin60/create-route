# Secrets Management

This policy applies to the Flutter mobile app, NestJS API, and local MySQL setup.

## Current configuration

The mobile app uses a Mapbox public access token named `ACCESS_TOKEN`, stored only in the ignored `apps/mobile/.env.json` and passed with `--dart-define-from-file`; see the [mobile setup guide](../../apps/mobile/README.md#mapbox-setup). A public `pk.` token is designed to ship inside the app, so the `--dart-define` rule below does not apply to it; never use a secret `sk.` token in the app. Routing and places providers have not been selected yet. The NestJS API reads local server and MySQL settings from environment variables. The safe template is [apps/api/.env.example](../../apps/api/.env.example).

The example database passwords are local-development values only. Replace them in your own ignored `apps/api/.env` file. Never reuse them in shared or production environments.

## Local development

From `apps/api`, copy the template and run the API:

```powershell
Copy-Item .env.example .env
npm run start:dev
```

On macOS/Linux, use `cp .env.example .env`. NestJS `ConfigModule` loads the local `.env` file. Do not put real credentials into `.env.example`; keep only variable names and safe placeholders there.

The repository `.gitignore` excludes `.env` and `.env.*` files, while allowing sanitized `.env.example` templates.

## Protect credentials

- Never commit real API keys, database passwords, private keys, signing material, or production credentials.
- Do not place confidential credentials in Dart/TypeScript source, mobile assets, `pubspec.yaml`, package manifests, or `--dart-define`. Values bundled into a mobile app can be extracted.
- Keep confidential service credentials on the server. Use an approved secret store for shared environments, deployments, and CI.
- Keep public client configuration, such as a non-secret API base URL, separate from credentials.
- Do not paste secret values into pull requests, issues, chat, logs, or documentation.

## If a secret is exposed

1. Revoke the exposed credential with its provider and create a replacement.
2. Store the replacement only in a local ignored environment file or an approved secret store.
3. Update the affected service and verify it with the replacement.
4. Remove the exposed value from tracked files. If it entered Git history, coordinate history cleanup with the repository owner; deleting the latest copy does not revoke it.
5. Report the incident without repeating the secret value.

See the [API setup guide](../../apps/api/README.md) for local configuration.
