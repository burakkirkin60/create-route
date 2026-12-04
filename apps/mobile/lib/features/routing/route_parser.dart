import 'dart:convert';

import '../map/geo_point.dart';
import 'route_models.dart';

/// Parses and validates JSON payloads returned by `POST /routes/calculate`.
RouteResult parseCalculateRouteResponse({
  required String responseBody,
  required String originCity,
  required String destinationCity,
  required GeoPoint fallbackOrigin,
  required GeoPoint fallbackDestination,
}) {
  if (responseBody.trim().isEmpty) {
    throw const RouteException('Routing server returned an empty response.');
  }

  final dynamic decoded;
  try {
    decoded = jsonDecode(responseBody);
  } on FormatException {
    throw const RouteException('Routing server returned malformed JSON.');
  }

  if (decoded is! Map<String, dynamic>) {
    throw const RouteException('Unexpected routing payload structure.');
  }

  final distanceRaw = decoded['distanceMeters'];
  final durationRaw = decoded['durationSeconds'];
  if (distanceRaw is! num || durationRaw is! num) {
    throw const RouteException(
      'Routing response is missing valid distance or duration.',
    );
  }

  final geometryRaw = decoded['geometry'];
  if (geometryRaw is! Map<String, dynamic>) {
    throw const RouteException('Routing response is missing geometry data.');
  }

  final coordinatesRaw = geometryRaw['coordinates'];
  if (coordinatesRaw is! List || coordinatesRaw.length < 2) {
    throw const RouteException(
      'Routing geometry must contain at least two coordinate points.',
    );
  }

  final geometryPoints = <GeoPoint>[];
  for (final item in coordinatesRaw) {
    if (item is! List || item.length < 2) {
      throw const RouteException('Invalid coordinate pair in route geometry.');
    }
    final lng = item[0];
    final lat = item[1];
    if (lng is! num || lat is! num) {
      throw const RouteException('Non-numeric coordinate in route geometry.');
    }
    // Backend GeoJSON uses [longitude, latitude]; GeoPoint uses (latitude, longitude).
    geometryPoints.add(GeoPoint(lat.toDouble(), lng.toDouble()));
  }

  final origin = _parseGeoPoint(decoded['origin']) ?? fallbackOrigin;
  final destination =
      _parseGeoPoint(decoded['destination']) ?? fallbackDestination;

  return RouteResult(
    originCity: originCity,
    destinationCity: destinationCity,
    origin: origin,
    destination: destination,
    distanceMeters: distanceRaw.round(),
    durationSeconds: durationRaw.round(),
    geometryPoints: List<GeoPoint>.unmodifiable(geometryPoints),
  );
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
