import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/map/route_line.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const ankara = GeoPoint(39.9334, 32.8597);
  const konya = GeoPoint(37.8746, 32.4932);
  const antalya = GeoPoint(36.8969, 30.7133);

  group('isValidGeoPoint', () {
    test('accepts normal and edge coordinates', () {
      expect(isValidGeoPoint(ankara), isTrue);
      expect(isValidGeoPoint(const GeoPoint(0, 0)), isTrue);
      expect(isValidGeoPoint(const GeoPoint(90, 180)), isTrue);
      expect(isValidGeoPoint(const GeoPoint(-90, -180)), isTrue);
    });

    test('rejects NaN and infinite coordinates', () {
      expect(isValidGeoPoint(const GeoPoint(double.nan, 32.8)), isFalse);
      expect(isValidGeoPoint(const GeoPoint(39.9, double.nan)), isFalse);
      expect(isValidGeoPoint(const GeoPoint(double.infinity, 32.8)), isFalse);
      expect(
        isValidGeoPoint(const GeoPoint(39.9, double.negativeInfinity)),
        isFalse,
      );
    });

    test('rejects out-of-range latitude and longitude', () {
      expect(isValidGeoPoint(const GeoPoint(90.1, 32.8)), isFalse);
      expect(isValidGeoPoint(const GeoPoint(-90.1, 32.8)), isFalse);
      expect(isValidGeoPoint(const GeoPoint(39.9, 180.1)), isFalse);
      expect(isValidGeoPoint(const GeoPoint(39.9, -180.1)), isFalse);
    });
  });

  group('validRoutePoints', () {
    test('returns an empty list for an empty route', () {
      expect(validRoutePoints(const []), isEmpty);
    });

    test('keeps a single valid point (too few for a line)', () {
      final points = validRoutePoints(const [ankara]);
      expect(points, [ankara]);
      expect(points.length < 2, isTrue);
    });

    test('drops NaN, infinite and out-of-range points', () {
      final points = validRoutePoints(const [
        ankara,
        GeoPoint(double.nan, 32.0),
        GeoPoint(38.5, double.infinity),
        konya,
        GeoPoint(120, 30),
        GeoPoint(37.0, -200),
        antalya,
      ]);
      expect(points, [ankara, konya, antalya]);
    });

    test('returns no points when every point is invalid', () {
      final points = validRoutePoints(const [
        GeoPoint(double.nan, double.nan),
        GeoPoint(100, 200),
      ]);
      expect(points, isEmpty);
    });

    test('keeps a valid route unchanged and in order', () {
      const route = [ankara, konya, antalya];
      expect(validRoutePoints(route), route);
      expect(validRoutePoints(route.reversed), [antalya, konya, ankara]);
    });
  });
}
