import 'geo_point.dart';

/// A place shown as a selectable marker on [MapScreen], for example a
/// tourist place recommendation. Kept separate from the places feature so
/// the map does not depend on it.
class MapPlaceMarker {
  const MapPlaceMarker({required this.id, required this.point});

  /// Identifier passed back through `MapScreen.onPlaceTap`.
  final String id;

  final GeoPoint point;
}
