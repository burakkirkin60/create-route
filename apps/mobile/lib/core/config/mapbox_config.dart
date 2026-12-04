/// Mapbox public access token (starts with `pk.`), read at build time.
///
/// Pass it with `flutter run --dart-define-from-file=.env.json`; see
/// `apps/mobile/README.md`. It is an empty string when no token was provided.
const String mapboxAccessToken = String.fromEnvironment('ACCESS_TOKEN');

/// Whether a Mapbox access token was provided at build time.
const bool hasMapboxAccessToken = mapboxAccessToken != '';
