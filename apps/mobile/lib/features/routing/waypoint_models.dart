import '../map/geo_point.dart';
import '../places/place_models.dart';

/// Maximum number of intermediate waypoints supported in v1 (SCRUM-44).
const int maxSupportedWaypointsV1 = 1;

/// Validates geographic coordinates against WGS84 bounds (`[-90, 90]`, `[-180, 180]`).
bool isValidCoordinate(double latitude, double longitude) {
  if (!latitude.isFinite || !longitude.isFinite) {
    return false;
  }
  return latitude >= -90.0 &&
      latitude <= 90.0 &&
      longitude >= -180.0 &&
      longitude <= 180.0;
}

/// Validates a [GeoPoint] instance against WGS84 bounds.
bool isValidGeoPoint(GeoPoint point) =>
    isValidCoordinate(point.latitude, point.longitude);

/// Exception thrown when waypoint creation or route-plan mutation violates
/// coordinate bounds, duplicate rules, or v1 single-waypoint constraints.
class WaypointValidationException implements Exception {
  const WaypointValidationException(this.message);

  final String message;

  @override
  String toString() => 'WaypointValidationException: $message';
}

/// Represents a validated intermediate stop (turistik/tarihi mekân) along a route.
///
/// [visitDurationMinutes] represents time spent sightseeing at the stop and is
/// strictly separated from driving duration calculated by the routing API.
class Waypoint {
  factory Waypoint({
    required String id,
    required String name,
    required double latitude,
    required double longitude,
    int? visitDurationMinutes,
  }) {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const WaypointValidationException('Waypoint id cannot be empty.');
    }

    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw const WaypointValidationException(
        'Waypoint name cannot be empty.',
      );
    }

    if (!isValidCoordinate(latitude, longitude)) {
      throw WaypointValidationException(
        'Invalid waypoint coordinates ($latitude, $longitude): expected lat in [-90, 90] and lng in [-180, 180].',
      );
    }

    if (visitDurationMinutes != null && visitDurationMinutes < 0) {
      throw WaypointValidationException(
        'Visit duration cannot be negative: $visitDurationMinutes.',
      );
    }

    return Waypoint._(
      id: trimmedId,
      name: trimmedName,
      latitude: latitude,
      longitude: longitude,
      visitDurationMinutes: visitDurationMinutes,
    );
  }

  const Waypoint._({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.visitDurationMinutes,
  });

  /// Adapts a Dev4 [PlaceRecommendation] entity into a validated [Waypoint].
  factory Waypoint.fromPlaceRecommendation(
    PlaceRecommendation place, {
    int? visitDurationMinutes,
  }) {
    return Waypoint(
      id: place.id,
      name: place.name,
      latitude: place.latitude,
      longitude: place.longitude,
      visitDurationMinutes: visitDurationMinutes,
    );
  }

  /// Deserializes a [Waypoint] from a JSON map.
  factory Waypoint.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final lat = json['latitude'] ?? json['lat'];
    final lng = json['longitude'] ?? json['lng'];
    final visitMinutes = json['visitDurationMinutes'];

    if (id is! String || name is! String || lat is! num || lng is! num) {
      throw const WaypointValidationException(
        'Invalid waypoint JSON payload: missing id, name, latitude, or longitude.',
      );
    }

    return Waypoint(
      id: id,
      name: name,
      latitude: lat.toDouble(),
      longitude: lng.toDouble(),
      visitDurationMinutes: visitMinutes is num ? visitMinutes.round() : null,
    );
  }

  final String id;
  final String name;
  final double latitude;
  final double longitude;

  /// Optional sightseeing duration at the place in minutes (kept separate from driving time).
  final int? visitDurationMinutes;

  /// Geographic coordinate pair in `(latitude, longitude)` order for map/client usage.
  GeoPoint get coordinate => GeoPoint(latitude, longitude);

  /// Serializes this waypoint for `POST /routes/calculate` API requests.
  Map<String, dynamic> toApiJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'lat': latitude,
      'lng': longitude,
    };
  }

  /// Full JSON serialization for state persistence and inter-module transfer.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      if (visitDurationMinutes != null)
        'visitDurationMinutes': visitDurationMinutes,
    };
  }

  Waypoint copyWith({
    String? id,
    String? name,
    double? latitude,
    double? longitude,
    int? visitDurationMinutes,
    bool clearVisitDuration = false,
  }) {
    return Waypoint(
      id: id ?? this.id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      visitDurationMinutes: clearVisitDuration
          ? null
          : (visitDurationMinutes ?? this.visitDurationMinutes),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Waypoint &&
        other.id == id &&
        other.name == name &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.visitDurationMinutes == visitDurationMinutes;
  }

  @override
  int get hashCode =>
      Object.hash(id, name, latitude, longitude, visitDurationMinutes);
}

/// Ordered route plan enforcing `Origin (A) -> [Waypoint] -> Destination (B)`.
///
/// Supports at most [maxSupportedWaypointsV1] (1) intermediate waypoint in v1,
/// prevents duplicate waypoint additions, and validates all coordinates before
/// dispatching requests to the routing service.
class RouteWaypointPlan {
  factory RouteWaypointPlan({
    required String originCity,
    required String destinationCity,
    required GeoPoint origin,
    required GeoPoint destination,
    List<Waypoint> waypoints = const <Waypoint>[],
  }) {
    final trimmedOriginCity = originCity.trim();
    final trimmedDestinationCity = destinationCity.trim();
    if (trimmedOriginCity.isEmpty || trimmedDestinationCity.isEmpty) {
      throw const WaypointValidationException(
        'Origin and destination city names cannot be empty.',
      );
    }

    if (!isValidGeoPoint(origin)) {
      throw WaypointValidationException(
        'Invalid origin coordinates (${origin.latitude}, ${origin.longitude}).',
      );
    }

    if (!isValidGeoPoint(destination)) {
      throw WaypointValidationException(
        'Invalid destination coordinates (${destination.latitude}, ${destination.longitude}).',
      );
    }

    if (_sameCoordinates(origin, destination)) {
      throw const WaypointValidationException(
        'Origin and destination coordinates cannot be identical.',
      );
    }

    if (waypoints.length > maxSupportedWaypointsV1) {
      throw WaypointValidationException(
        'Version 1 supports at most $maxSupportedWaypointsV1 waypoint, got ${waypoints.length}.',
      );
    }

    final seenIds = <String>{};
    for (final wp in waypoints) {
      if (!seenIds.add(wp.id)) {
        throw WaypointValidationException(
          'Duplicate waypoint id "${wp.id}" is not allowed.',
        );
      }
      if (_sameCoordinates(wp.coordinate, origin) ||
          _sameCoordinates(wp.coordinate, destination)) {
        throw WaypointValidationException(
          'Waypoint "${wp.name}" cannot have the same coordinates as origin or destination.',
        );
      }
    }

    return RouteWaypointPlan._(
      originCity: trimmedOriginCity,
      destinationCity: trimmedDestinationCity,
      origin: origin,
      destination: destination,
      waypoints: List<Waypoint>.unmodifiable(waypoints),
    );
  }

  const RouteWaypointPlan._({
    required this.originCity,
    required this.destinationCity,
    required this.origin,
    required this.destination,
    required this.waypoints,
  });

  final String originCity;
  final String destinationCity;
  final GeoPoint origin;
  final GeoPoint destination;
  final List<Waypoint> waypoints;

  /// Active intermediate waypoint in v1, or `null` when planning a direct route.
  Waypoint? get activeWaypoint => waypoints.isEmpty ? null : waypoints.first;

  bool get hasWaypoint => waypoints.isNotEmpty;

  /// Ordered sequence of coordinates passed to the routing engine:
  /// `[origin, ...waypoints, destination]` (`A -> Waypoint -> B`).
  List<GeoPoint> get orderedCoordinates =>
      List<GeoPoint>.unmodifiable(<GeoPoint>[
        origin,
        for (final wp in waypoints) wp.coordinate,
        destination,
      ]);

  /// Adds [waypoint] to the plan while enforcing v1 single-waypoint and
  /// duplicate-prevention rules.
  RouteWaypointPlan addWaypoint(Waypoint waypoint) {
    if (waypoints.any((existing) => existing.id == waypoint.id)) {
      throw WaypointValidationException(
        'Waypoint "${waypoint.id}" is already added to the route.',
      );
    }
    if (waypoints.length >= maxSupportedWaypointsV1) {
      throw const WaypointValidationException(
        'Only one intermediate waypoint is supported in v1. Replace or remove the existing waypoint first.',
      );
    }
    return RouteWaypointPlan(
      originCity: originCity,
      destinationCity: destinationCity,
      origin: origin,
      destination: destination,
      waypoints: <Waypoint>[...waypoints, waypoint],
    );
  }

  /// Replaces the current waypoint with [waypoint] (or sets it if none exists).
  RouteWaypointPlan replaceWaypoint(Waypoint waypoint) {
    return RouteWaypointPlan(
      originCity: originCity,
      destinationCity: destinationCity,
      origin: origin,
      destination: destination,
      waypoints: <Waypoint>[waypoint],
    );
  }

  /// Returns a plan with all intermediate waypoints removed (`A -> B`).
  RouteWaypointPlan clearWaypoints() {
    if (waypoints.isEmpty) return this;
    return RouteWaypointPlan(
      originCity: originCity,
      destinationCity: destinationCity,
      origin: origin,
      destination: destination,
    );
  }

  /// Serializes this plan into the request body expected by `POST /routes/calculate`.
  Map<String, dynamic> toCalculateRequestJson() {
    return <String, dynamic>{
      'origin': <String, double>{
        'lat': origin.latitude,
        'lng': origin.longitude,
      },
      'destination': <String, double>{
        'lat': destination.latitude,
        'lng': destination.longitude,
      },
      if (waypoints.isNotEmpty)
        'waypoints': waypoints.map((wp) => wp.toApiJson()).toList(),
    };
  }

  static bool _sameCoordinates(GeoPoint a, GeoPoint b) {
    const epsilon = 1e-6;
    return (a.latitude - b.latitude).abs() < epsilon &&
        (a.longitude - b.longitude).abs() < epsilon;
  }
}
