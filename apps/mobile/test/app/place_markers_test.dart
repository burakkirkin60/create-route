import 'package:create_route/app/place_markers.dart';
import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/map/map_place_marker.dart';
import 'package:create_route/features/places/place_models.dart';
import 'package:flutter_test/flutter_test.dart';

PlaceRecommendation _place(
  String id, {
  String name = 'Yer',
  double latitude = 37.0,
  double longitude = 31.0,
  String category = 'touristic',
}) {
  return PlaceRecommendation(
    id: id,
    name: name,
    latitude: latitude,
    longitude: longitude,
    category: category,
    categories: const [],
    distanceFromRouteMeters: 100,
    distanceFromStartMeters: 1000,
    media: const PlaceMedia(),
  );
}

void main() {
  group('placeMarkersFor (SCRUM-119)', () {
    test('returns no markers for no places', () {
      expect(placeMarkersFor(const []), isEmpty);
    });

    test('carries id, point, name and category in the original order', () {
      final markers = placeMarkersFor([
        _place('p1', name: 'Aspendos', category: 'historical'),
        _place('p2', name: 'Kaleiçi', latitude: 36.88, longitude: 30.70),
        _place('p3', name: 'Çarşı', category: 'shopping'),
      ]);

      expect(markers, const [
        MapPlaceMarker(
          id: 'p1',
          point: GeoPoint(37.0, 31.0),
          name: 'Aspendos',
          category: PlaceMarkerCategory.historical,
        ),
        MapPlaceMarker(
          id: 'p2',
          point: GeoPoint(36.88, 30.70),
          name: 'Kaleiçi',
          category: PlaceMarkerCategory.touristic,
        ),
        MapPlaceMarker(
          id: 'p3',
          point: GeoPoint(37.0, 31.0),
          name: 'Çarşı',
          category: PlaceMarkerCategory.other,
        ),
      ]);
    });

    test('skips places with invalid coordinates without throwing', () {
      final markers = placeMarkersFor([
        _place('nan', latitude: double.nan),
        _place('inf', longitude: double.infinity),
        _place('lat', latitude: 91),
        _place('lng', longitude: -181),
        _place('ok'),
      ]);

      expect(markers.map((marker) => marker.id), ['ok']);
    });

    test('keeps only the first place of a duplicate id', () {
      final markers = placeMarkersFor([
        _place('p1', name: 'First'),
        _place('p2'),
        _place('p1', name: 'Second'),
      ]);

      expect(markers.map((marker) => marker.id), ['p1', 'p2']);
      expect(markers.first.name, 'First');
    });

    test('an invalid first copy does not hide a valid later one', () {
      final markers = placeMarkersFor([
        _place('p1', latitude: double.nan),
        _place('p1', name: 'Valid'),
      ]);

      expect(markers, hasLength(1));
      expect(markers.single.name, 'Valid');
    });

    test('handles many places', () {
      final places = [
        for (var i = 0; i < 2000; i++) _place('p$i', latitude: 36 + i / 10000),
      ];
      expect(placeMarkersFor(places), hasLength(2000));
    });

    group('waypoint (SCRUM-121)', () {
      final places = [_place('p1'), _place('p2'), _place('p3')];

      test('leaves out the place added as the waypoint', () {
        expect(
          placeMarkersFor(places, waypointId: 'p2').map((m) => m.id),
          ['p1', 'p3'],
        );
      });

      test('keeps every place without a waypoint or an unknown one', () {
        expect(placeMarkersFor(places), hasLength(3));
        expect(placeMarkersFor(places, waypointId: 'other'), hasLength(3));
      });

      test('a duplicate of the waypoint id is left out too', () {
        final markers = placeMarkersFor(
          [...places, _place('p2', name: 'Copy')],
          waypointId: 'p2',
        );
        expect(markers.map((m) => m.id), ['p1', 'p3']);
      });
    });
  });
}
