import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/map/map_waypoint_marker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const aspendos = MapWaypointMarker(
    point: GeoPoint(36.94, 31.17),
    name: 'Aspendos',
  );

  test('markers with the same point and name are equal', () {
    const copy = MapWaypointMarker(
      point: GeoPoint(36.94, 31.17),
      name: 'Aspendos',
    );

    expect(copy, aspendos);
    expect(copy.hashCode, aspendos.hashCode);
  });

  test('a different point or name is a different marker', () {
    expect(
      const MapWaypointMarker(point: GeoPoint(37.0, 31.17), name: 'Aspendos'),
      isNot(aspendos),
    );
    expect(
      const MapWaypointMarker(point: GeoPoint(36.94, 31.17), name: 'Perge'),
      isNot(aspendos),
    );
  });
}
