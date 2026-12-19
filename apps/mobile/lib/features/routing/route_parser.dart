import 'dart:convert';

import '../map/geo_point.dart';
import 'route_models.dart';
import 'waypoint_models.dart';

/// Parses and validates JSON payloads returned by `POST /routes/calculate`.
RouteResult parseCalculateRouteResponse({
  required String responseBody,
  required String originCity,
  required String destinationCity,
  required GeoPoint fallbackOrigin,
  required GeoPoint fallbackDestination,
  List<Waypoint> fallbackWaypoints = const <Waypoint>[],
}) {
  if (responseBody.trim().isEmpty) {
    throw const RouteException(
      'Routing server returned an empty response.',
      kind: RouteErrorKind.malformedResponse,
    );
  }

  final dynamic decoded;
  try {
    decoded = jsonDecode(responseBody);
  } on FormatException {
    throw const RouteException(
      'Routing server returned malformed JSON.',
      kind: RouteErrorKind.malformedResponse,
    );
  }

  if (decoded is! Map<String, dynamic>) {
    throw const RouteException(
      'Unexpected routing payload structure.',
      kind: RouteErrorKind.malformedResponse,
    );
  }

  final distanceRaw = decoded['distanceMeters'];
  final durationRaw = decoded['durationSeconds'];
  if (distanceRaw is! num || durationRaw is! num) {
    throw const RouteException(
      'Routing response is missing valid distance or duration.',
      kind: RouteErrorKind.malformedResponse,
    );
  }

  final geometryRaw = decoded['geometry'];
  if (geometryRaw is! Map<String, dynamic>) {
    throw const RouteException(
      'Routing response is missing geometry data.',
      kind: RouteErrorKind.malformedResponse,
    );
  }

  final coordinatesRaw = geometryRaw['coordinates'];
  if (coordinatesRaw is! List || coordinatesRaw.length < 2) {
    throw const RouteException(
      'Routing geometry must contain at least two coordinate points.',
      kind: RouteErrorKind.malformedResponse,
    );
  }

  final geometryPoints = <GeoPoint>[];
  for (final item in coordinatesRaw) {
    if (item is! List || item.length < 2) {
      throw const RouteException(
        'Invalid coordinate pair in route geometry.',
        kind: RouteErrorKind.malformedResponse,
      );
    }
    final lng = item[0];
    final lat = item[1];
    if (lng is! num || lat is! num) {
      throw const RouteException(
        'Non-numeric coordinate in route geometry.',
        kind: RouteErrorKind.malformedResponse,
      );
    }
    final latDouble = lat.toDouble();
    final lngDouble = lng.toDouble();
    if (!isValidCoordinate(latDouble, lngDouble)) {
      throw const RouteException(
        'Out-of-bounds coordinate in route geometry.',
        kind: RouteErrorKind.malformedResponse,
      );
    }
    geometryPoints.add(GeoPoint(latDouble, lngDouble));
  }

  final origin = _parseGeoPoint(decoded['origin']) ?? fallbackOrigin;
  final destination =
      _parseGeoPoint(decoded['destination']) ?? fallbackDestination;
  final waypoints = _parseWaypoints(decoded['waypoints'], fallbackWaypoints);

  return RouteResult(
    originCity: originCity,
    destinationCity: destinationCity,
    origin: origin,
    destination: destination,
    distanceMeters: distanceRaw.round(),
    durationSeconds: durationRaw.round(),
    geometryPoints: List<GeoPoint>.unmodifiable(geometryPoints),
    waypoints: List<Waypoint>.unmodifiable(waypoints),
  );
}

List<Waypoint> _parseWaypoints(
  dynamic raw,
  List<Waypoint> fallbackWaypoints,
) {
  if (raw == null) {
    return fallbackWaypoints;
  }
  if (raw is! List) {
    throw const RouteException(
      'Invalid waypoints list in routing response.',
      kind: RouteErrorKind.malformedResponse,
    );
  }

  final fallbackById = <String, Waypoint>{
    for (final wp in fallbackWaypoints) wp.id: wp,
  };

  final parsed = <Waypoint>[];
  for (final item in raw) {
    if (item is! Map<String, dynamic>) {
      throw const RouteException(
        'Invalid waypoint item in routing response.',
        kind: RouteErrorKind.malformedResponse,
      );
    }
    try {
      final wp = Waypoint.fromJson(item);
      final preservedVisitDuration =
          wp.visitDurationMinutes ?? fallbackById[wp.id]?.visitDurationMinutes;
      parsed.add(
        preservedVisitDuration == null
            ? wp
            : wp.copyWith(visitDurationMinutes: preservedVisitDuration),
      );
    } on WaypointValidationException catch (error) {
      throw RouteException(
        error.message,
        kind: RouteErrorKind.malformedResponse,
      );
    }
  }
  return parsed;
}

GeoPoint? _parseGeoPoint(dynamic raw) {
  if (raw is! Map<String, dynamic>) {
    return null;
  }
  final lat = raw['lat'];
  final lng = raw['lng'];
  if (lat is! num || lng is! num) {
    return null;
  }
  return GeoPoint(lat.toDouble(), lng.toDouble());
}
