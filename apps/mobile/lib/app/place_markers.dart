import '../features/map/geo_point.dart';
import '../features/map/map_place_marker.dart';
import '../features/map/route_line.dart';
import '../features/places/place_models.dart';

/// Converts place recommendations into map markers (SCRUM-119).
///
/// Keeps the order of [places] and never throws on bad data:
/// - places whose coordinates fail [isValidGeoPoint] (NaN, infinite, out of
///   range) are skipped;
/// - for a repeated id only the first place is kept, so the map never draws
///   two markers that answer to the same tap;
/// - the place with [waypointId], if any, is left out: once added to the
///   route it is drawn as the purple "1" waypoint marker instead of a
///   second, normal suggestion marker on top of it (SCRUM-121).
List<MapPlaceMarker> placeMarkersFor(
  List<PlaceRecommendation> places, {
  String? waypointId,
}) {
  final seenIds = <String>{};
  final markers = <MapPlaceMarker>[];
  for (final place in places) {
    final point = GeoPoint(place.latitude, place.longitude);
    if (!isValidGeoPoint(point)) continue;
    if (!seenIds.add(place.id)) continue;
    if (place.id == waypointId) continue;
    markers.add(
      MapPlaceMarker(
        id: place.id,
        point: point,
        name: place.name,
        category: placeMarkerCategoryFor(place.category),
      ),
    );
  }
  return markers;
}
