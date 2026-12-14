import 'geo_point.dart';

/// Whether [point] can be drawn on the map: both coordinates are finite
/// numbers, the latitude is within -90..90 and the longitude within
/// -180..180 (SCRUM-116).
bool isValidGeoPoint(GeoPoint point) {
  final lat = point.latitude;
  final lng = point.longitude;
  return lat.isFinite &&
      lng.isFinite &&
      lat >= -90 &&
      lat <= 90 &&
      lng >= -180 &&
      lng <= 180;
}

/// Returns the points of [points] that pass [isValidGeoPoint], in their
/// original order, so a broken route never draws a broken line.
///
/// The map draws a route line only when at least two points remain.
List<GeoPoint> validRoutePoints(Iterable<GeoPoint> points) {
  return [
    for (final point in points)
      if (isValidGeoPoint(point)) point,
  ];
}
