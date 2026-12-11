import 'dart:io';

/// Base URL of the Create Route API, read at build time.
///
/// Pass `API_BASE_URL` in `.env.json` (used with
/// `--dart-define-from-file=.env.json`) to point the app at another host,
/// for example `http://192.168.1.20:3000` when running on a real phone.
const String _apiBaseUrlOverride = String.fromEnvironment('API_BASE_URL');

/// The API base URL the app should use on this device.
String get apiBaseUrl => resolveApiBaseUrl(
      override: _apiBaseUrlOverride,
      isAndroid: Platform.isAndroid,
    );

/// Returns [override] without a trailing slash when it is set; otherwise the
/// local development API (`10.0.2.2` reaches the host from an Android
/// emulator, `127.0.0.1` works on iOS simulators and desktop).
String resolveApiBaseUrl({
  required String override,
  required bool isAndroid,
}) {
  final trimmed = override.trim();
  if (trimmed.isNotEmpty) {
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }
  return isAndroid ? 'http://10.0.2.2:3000' : 'http://127.0.0.1:3000';
}
