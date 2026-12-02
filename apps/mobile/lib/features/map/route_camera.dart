import 'geo_point.dart';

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
