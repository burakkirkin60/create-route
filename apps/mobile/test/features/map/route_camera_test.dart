import 'package:create_route/features/map/city_coordinates.dart';
import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/map/route_camera.dart';
import 'package:create_route/features/map/route_line.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const istanbul = GeoPoint(41.0082, 28.9784);
  const antalya = GeoPoint(36.8969, 30.7133);

  test('computes south-west and north-east corners', () {
    final bounds = routeBoundsFor(istanbul, antalya);

    expect(bounds.southWest, const GeoPoint(36.8969, 28.9784));
    expect(bounds.northEast, const GeoPoint(41.0082, 30.7133));
  });

  test('gives the same bounds whatever the order of the points', () {
    final forward = routeBoundsFor(istanbul, antalya);
    final backward = routeBoundsFor(antalya, istanbul);

    expect(backward.southWest, forward.southWest);
    expect(backward.northEast, forward.northEast);
  });

  test('center is the midpoint of the two points', () {
    final center = routeBoundsFor(istanbul, antalya).center;

    expect(center.latitude, closeTo(38.95255, 1e-9));
    expect(center.longitude, closeTo(29.84585, 1e-9));
  });

  test('handles two identical points', () {
    final bounds = routeBoundsFor(istanbul, istanbul);

    expect(bounds.southWest, istanbul);
    expect(bounds.northEast, istanbul);
    expect(bounds.center, istanbul);
  });

  test('routeBoundsForPoints covers every point of a route line', () {
    // A line that bends further east than either end point.
    const bend = GeoPoint(38.5, 33.2);
    final bounds = routeBoundsForPoints([istanbul, bend, antalya]);
    expect(bounds.southWest, const GeoPoint(36.8969, 28.9784));
    expect(bounds.northEast, const GeoPoint(41.0082, 33.2));
  });

  test('routeBoundsForPoints matches routeBoundsFor for two points', () {
    final fromList = routeBoundsForPoints([antalya, istanbul]);
    final fromPair = routeBoundsFor(antalya, istanbul);
    expect(fromList.southWest, fromPair.southWest);
    expect(fromList.northEast, fromPair.northEast);
  });

  test('routeBoundsForPoints rejects an empty list', () {
    expect(() => routeBoundsForPoints(const []), throwsArgumentError);
  });

  group('routeBoundsForPoints with realistic routes (SCRUM-116)', () {
    GeoPoint city(String name) => cityCoordinates[name]!;

    /// Checks that every point lies inside (or on the edge of) [bounds] and
    /// that each edge of the box touches at least one point, i.e. the box is
    /// as small as possible.
    void expectTightBounds(RouteBounds bounds, List<GeoPoint> points) {
      for (final point in points) {
        expect(
          point.latitude,
          inInclusiveRange(
              bounds.southWest.latitude, bounds.northEast.latitude),
          reason: '$point latitude is outside the bounds',
        );
        expect(
          point.longitude,
          inInclusiveRange(
            bounds.southWest.longitude,
            bounds.northEast.longitude,
          ),
          reason: '$point longitude is outside the bounds',
        );
      }
      final lats = points.map((p) => p.latitude);
      final lngs = points.map((p) => p.longitude);
      expect(bounds.southWest.latitude, lats.reduce((a, b) => a < b ? a : b));
      expect(bounds.northEast.latitude, lats.reduce((a, b) => a > b ? a : b));
      expect(bounds.southWest.longitude, lngs.reduce((a, b) => a < b ? a : b));
      expect(bounds.northEast.longitude, lngs.reduce((a, b) => a > b ? a : b));
    }

    test('Ankara → Antalya bends west of both cities', () {
      final route = [
        city('Ankara'),
        const GeoPoint(39.58, 32.14), // Polatlı
        const GeoPoint(38.75, 30.56), // Afyonkarahisar, west of Antalya
        const GeoPoint(37.76, 30.55), // Isparta
        city('Antalya'),
      ];
      final bounds = routeBoundsForPoints(route);

      expectTightBounds(bounds, route);
      // The west edge comes from the bend, not from an end point.
      expect(bounds.southWest.longitude, 30.55);
    });

    test('İstanbul → Van crosses the whole country', () {
      final route = [
        city('İstanbul'),
        const GeoPoint(40.74, 31.61), // Bolu
        city('Ankara'),
        const GeoPoint(39.75, 37.02), // Sivas
        const GeoPoint(39.90, 41.27), // Erzurum
        const GeoPoint(39.23, 42.86), // Patnos
        city('Van'),
      ];
      expectTightBounds(routeBoundsForPoints(route), route);
    });

    test('Edirne → Hakkari bends east of Hakkari', () {
      final route = [
        city('Edirne'),
        city('İstanbul'),
        city('Ankara'),
        const GeoPoint(38.72, 35.49), // Kayseri
        const GeoPoint(38.35, 38.31), // Malatya
        city('Van'),
        const GeoPoint(38.04, 44.01), // Başkale, east of Hakkari
        city('Hakkari'),
      ];
      final bounds = routeBoundsForPoints(route);

      expectTightBounds(bounds, route);
      expect(bounds.northEast.longitude, 44.01);
      expect(bounds.southWest.latitude, city('Hakkari').latitude);
    });

    test('Ankara → Kırıkkale, a short route with a small bend north', () {
      final route = [
        city('Ankara'),
        const GeoPoint(39.92, 33.23), // Elmadağ
        const GeoPoint(39.95, 33.40),
        city('Kırıkkale'),
      ];
      final bounds = routeBoundsForPoints(route);

      expectTightBounds(bounds, route);
      expect(bounds.northEast.latitude, 39.95);
    });

    test('bounds of a route with invalid points cover only the valid ones', () {
      final raw = [
        city('Ankara'),
        const GeoPoint(double.nan, 31.0),
        const GeoPoint(38.75, 30.56),
        const GeoPoint(95, 200),
        city('Antalya'),
      ];
      final valid = validRoutePoints(raw);
      final bounds = routeBoundsForPoints(valid);

      expect(valid, hasLength(3));
      expectTightBounds(bounds, valid);
      expect(bounds.northEast.latitude.isFinite, isTrue);
    });

    test('end points alone still give bounds when the line is unusable', () {
      final origin = city('Ankara');
      final destination = city('Antalya');
      final line = validRoutePoints(const [GeoPoint(double.nan, 0)]);
      final bounds = routeBoundsForPoints([origin, destination, ...line]);

      expectTightBounds(bounds, [origin, destination]);
    });
  });

  group('routeFitPoints (SCRUM-118)', () {
    const ankara = GeoPoint(39.9334, 32.8597);
    const aspendos = GeoPoint(36.94, 31.17);

    test('includes start, waypoint, destination and the line', () {
      final points = routeFitPoints(
        origin: ankara,
        waypoint: aspendos,
        destination: antalya,
        line: const [GeoPoint(38.5, 32.0)],
      );

      expect(points, const [
        ankara,
        aspendos,
        antalya,
        GeoPoint(38.5, 32.0),
      ]);
    });

    test('a waypoint outside the line widens the camera bounds', () {
      // The waypoint is west of both end points and the line.
      const west = GeoPoint(38.0, 27.0);
      final bounds = routeBoundsForPoints(
        routeFitPoints(origin: ankara, waypoint: west, destination: antalya),
      );

      expect(bounds.southWest.longitude, 27.0);
    });

    test('works without a waypoint', () {
      expect(
        routeFitPoints(origin: ankara, destination: antalya),
        const [ankara, antalya],
      );
    });

    test('leaves out invalid points and returns empty without any', () {
      expect(
        routeFitPoints(
          origin: ankara,
          waypoint: const GeoPoint(double.nan, 31.0),
          destination: const GeoPoint(95, 30.0),
        ),
        const [ankara],
      );
      expect(routeFitPoints(), isEmpty);
    });
  });
}
