import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/map/route_camera.dart';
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
}
