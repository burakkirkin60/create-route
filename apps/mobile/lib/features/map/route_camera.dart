import 'geo_point.dart';
import 'route_line.dart';

/// The smallest latitude/longitude box that contains a route's two end points.
class RouteBounds {
  const RouteBounds({required this.southWest, required this.northEast});

  /// Bottom-left corner (smallest latitude and longitude).
  final GeoPoint southWest;

  /// Top-right corner (largest latitude and longitude).
  final GeoPoint northEast;

  /// The middle of the box.
  GeoPoint get center => GeoPoint(
        (southWest.latitude + northEast.latitude) / 2,
        (southWest.longitude + northEast.longitude) / 2,
      );
}

/// Returns the bounds that contain both [a] and [b], whatever their order.
///
/// Türkiye is far from the 180° meridian, so no wrap-around handling is
/// needed. If [a] and [b] are the same point, the box has zero size; the map
/// limits the zoom in that case.
RouteBounds routeBoundsFor(GeoPoint a, GeoPoint b) {
  return RouteBounds(
    southWest: GeoPoint(
      a.latitude < b.latitude ? a.latitude : b.latitude,
      a.longitude < b.longitude ? a.longitude : b.longitude,
    ),
    northEast: GeoPoint(
      a.latitude > b.latitude ? a.latitude : b.latitude,
      a.longitude > b.longitude ? a.longitude : b.longitude,
    ),
  );
}

/// Returns the bounds that contain every point in [points], e.g. the whole
/// route line plus its end points. [points] must not be empty.
RouteBounds routeBoundsForPoints(Iterable<GeoPoint> points) {
  final iterator = points.iterator;
  if (!iterator.moveNext()) {
    throw ArgumentError.value(points, 'points', 'must not be empty');
  }
  var minLat = iterator.current.latitude;
  var maxLat = minLat;
  var minLng = iterator.current.longitude;
  var maxLng = minLng;
  while (iterator.moveNext()) {
    final point = iterator.current;
    if (point.latitude < minLat) minLat = point.latitude;
    if (point.latitude > maxLat) maxLat = point.latitude;
    if (point.longitude < minLng) minLng = point.longitude;
    if (point.longitude > maxLng) maxLng = point.longitude;
  }
  return RouteBounds(
    southWest: GeoPoint(minLat, minLng),
    northEast: GeoPoint(maxLat, maxLng),
  );
}

/// The points the camera must fit to show the whole route (SCRUM-118): the
/// start, the optional intermediate stop, the destination and every point of
/// the route line. Missing or invalid points (see [isValidGeoPoint]) are
/// left out, so the result may be empty.
List<GeoPoint> routeFitPoints({
  GeoPoint? origin,
  GeoPoint? waypoint,
  GeoPoint? destination,
  Iterable<GeoPoint> line = const [],
}) {
  return validRoutePoints([
    if (origin != null) origin,
    if (waypoint != null) waypoint,
    if (destination != null) destination,
    ...line,
  ]);
}
