# Mobile App

This directory contains the Create Route Flutter client. The backend is maintained separately in `../api`.

## First-time setup

1. Install the Flutter SDK and the Android and/or iOS development tools you plan to use. The team uses Flutter 3.50.1 (Dart 3.14.0); use the same version to keep `pubspec.lock` consistent.
2. The native platform projects (`android/` and `ios/`) are already committed. They were generated from this directory with:

   ```sh
   flutter create --platforms=android,ios --org com.createroute --project-name create_route .
   ```

   The application ID is `com.createroute.create_route`. Do not regenerate the platform folders unless the team agrees; if you do, review the generated changes and keep the existing app source and package configuration.
3. Fetch dependencies:

   ```sh
   flutter pub get
   ```

4. Set up a Mapbox access token as described in [Mapbox setup](#mapbox-setup). The app runs without a token, but the map screen shows a "token is missing" message instead of a map.
5. Start the app on a connected device or emulator:

   ```sh
   flutter run --dart-define-from-file=.env.json
   ```

## Mapbox setup

The app uses [`mapbox_maps_flutter`](https://pub.dev/packages/mapbox_maps_flutter), pinned to `2.31.1`. It was chosen when the team was on Flutter 3.35.7; 2.30.8/2.31.2+ are Swift Package Manager–only on iOS. With Flutter 3.50.1 it builds, but Flutter warns that it applies the Kotlin Gradle Plugin, which future Flutter versions will reject. Upgrading to a 3.x release that supports Built-in Kotlin is a planned follow-up; check it with the team before changing the version.

The app reads a Mapbox **public** access token (starts with `pk.`) at build time with `String.fromEnvironment('ACCESS_TOKEN')` and sets it once in `lib/main.dart`. The token lives in `.env.json`, which is git-ignored. Never put a real token in a tracked file, and never use a secret token (`sk.`) in the app.

### 1. Create a Mapbox account

1. Sign up at [account.mapbox.com](https://account.mapbox.com/auth/signup/). Demo access does not require a payment card.
2. Demo/free usage is capped; see the [Mapbox pricing page](https://www.mapbox.com/pricing) for current limits and keep usage low during development.

### 2. Copy your default public token

Open the [Access tokens page](https://account.mapbox.com/access-tokens/) in your Mapbox account and copy the **Default public token** (it starts with `pk.`).

### 3. Fill `.env.json`

From this directory (`apps/mobile`), copy the template if `.env.json` does not exist yet:

```powershell
Copy-Item env.example.json .env.json
```

On macOS/Linux, use `cp env.example.json .env.json`. Then put your token in `.env.json`:

```json
{
  "ACCESS_TOKEN": "pk.your_token_here"
}
```

`env.example.json` is the tracked template and must keep only the placeholder.

### 4. Run the app with the token

From the command line:

```sh
flutter run --dart-define-from-file=.env.json
```

Use the same flag for builds, for example `flutter build apk --dart-define-from-file=.env.json`.

In Android Studio:

1. Open **Run > Edit Configurations...**.
2. Select the Flutter configuration for `lib/main.dart`.
3. In **Additional run args**, enter `--dart-define-from-file=.env.json`.
4. Click **OK** and run the app.

If the token is missing or empty, the app still starts and `MapScreen` shows a message explaining how to add it.

## Connect to the API

Routes and tourist places come from the NestJS API in `../api`, so start it first (see `../api/README.md`). The app reads the API address from `API_BASE_URL` in `.env.json`:

- Leave it empty (`""`) to use the local API: `http://10.0.2.2:3000` on the Android emulator, `http://127.0.0.1:3000` on the iOS simulator and desktop.
- On a real phone, set it to your computer's address on the same Wi-Fi network, for example `"API_BASE_URL": "http://192.168.1.20:3000"`. The API listens on `127.0.0.1` by default; set `HOST=0.0.0.0` in `../api/.env` so the phone can reach it.

Shared screen state (selected cities, route, places) lives in `lib/app/state/` (`RoutePlannerController`, provided by `RoutePlannerScope`).

### iOS

iOS configuration is a follow-up task and requires macOS with Xcode. The iOS deployment target is already set to 14.0, as `mapbox_maps_flutter` requires. On macOS, also make sure the generated `ios/Podfile` uses `platform :ios, '14.0'`.

## Dependency rules

- Add a package only when a specific app requirement needs it. Prefer `flutter pub add <package>` and review the package's maintenance, license, and platform support.
- Commit `pubspec.lock` so developers resolve the same package versions.
- Keep credentials out of `pubspec.yaml` and source code. Use local ignored configuration or the platform's secret management.

See [project structure conventions](../../docs/architecture/project-structure.md) for source layout and naming.
