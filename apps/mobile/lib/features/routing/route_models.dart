import '../map/geo_point.dart';

/// Standard route data model produced by the routing service (SCRUM-41).
class RouteResult {
  const RouteResult({
    required this.originCity,
    required this.destinationCity,
    required this.origin,
    required this.destination,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.geometryPoints,
  });

  final String originCity;
  final String destinationCity;
  final GeoPoint origin;
  final GeoPoint destination;
  final int distanceMeters;
  final int durationSeconds;
  final List<GeoPoint> geometryPoints;

  /// Total distance formatted in kilometers (e.g., "550.0 km").
  String get formattedDistanceKm =>
      '${(distanceMeters / 1000).toStringAsFixed(1)} km';

  /// Total duration formatted as hours and minutes (e.g., "6 sa 17 dk").
  String get formattedDuration {
    final totalMinutes = (durationSeconds / 60).round();
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (hours == 0) {
      return '$minutes dk';
    }
    return '$hours sa $minutes dk';
  }
}

/// Exception thrown when route calculation or response parsing fails.
class RouteException implements Exception {
  const RouteException(this.message);

  final String message;

  @override
  String toString() => 'RouteException: $message';
}
