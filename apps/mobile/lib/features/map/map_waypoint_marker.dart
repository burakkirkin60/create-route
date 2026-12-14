import 'geo_point.dart';

/// The intermediate stop (a tourist place added to the route) shown on
/// [MapScreen] between the "A" and "B" markers (SCRUM-118).
///
/// Kept separate from the routing feature's `Waypoint` so the map does not
/// depend on it; the app layer converts one into the other.
class MapWaypointMarker {
  const MapWaypointMarker({required this.point, required this.name});

  final GeoPoint point;

  /// Place name shown as "Ara durak: <name>" when the marker is tapped.
  final String name;

  // Value equality lets MapScreen notice when the waypoint really changed
  // and redraw only then.
  @override
  bool operator ==(Object other) =>
      other is MapWaypointMarker && other.point == point && other.name == name;

  @override
  int get hashCode => Object.hash(point, name);

  @override
  String toString() => 'MapWaypointMarker($name, $point)';
}
