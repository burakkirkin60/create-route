import '../map/geo_point.dart';
import 'waypoint_models.dart';

/// Standard route data model produced by the routing service (SCRUM-41, SCRUM-45).
class RouteResult {
  const RouteResult({
    required this.originCity,
    required this.destinationCity,
    required this.origin,
    required this.destination,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.geometryPoints,
    this.waypoints = const <Waypoint>[],
  });

  final String originCity;
  final String destinationCity;
  final GeoPoint origin;
  final GeoPoint destination;
  final int distanceMeters;
  final int durationSeconds;
  final List<GeoPoint> geometryPoints;
  final List<Waypoint> waypoints;

  bool get hasWaypoint => waypoints.isNotEmpty;

  Waypoint? get activeWaypoint => waypoints.isEmpty ? null : waypoints.first;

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

/// Typed error categories for routing failures (SCRUM-47).
enum RouteErrorKind {
  invalidInput,
  noRouteFound,
  timeout,
  network,
  rateLimited,
  unauthorized,
  serverError,
  malformedResponse,
}

/// Exception thrown when route calculation or response parsing fails.
class RouteException implements Exception {
  const RouteException(
    this.message, {
    this.kind = RouteErrorKind.serverError,
    this.statusCode,
  });

  final String message;
  final RouteErrorKind kind;
  final int? statusCode;

  @override
  String toString() => 'RouteException($kind):$message';
}
