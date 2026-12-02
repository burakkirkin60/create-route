import 'package:create_route/features/city_selection/turkey_cities.dart';
import 'package:create_route/features/map/city_coordinates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every city in turkeyCities has coordinates', () {
    final missing =
        turkeyCities.where((city) => !cityCoordinates.containsKey(city));

    expect(missing, isEmpty);
  });

  test('has no extra or misspelled city names', () {
    final unknown =
        cityCoordinates.keys.where((city) => !turkeyCities.contains(city));

    expect(unknown, isEmpty);
    expect(cityCoordinates.length, 81);
  });

  test('every coordinate is inside Türkiye\'s bounding box', () {
    for (final entry in cityCoordinates.entries) {
      final point = entry.value;
      expect(
        point.latitude,
        inInclusiveRange(35.8, 42.2),
        reason: '${entry.key} latitude',
      );
      expect(
        point.longitude,
        inInclusiveRange(25.6, 44.9),
        reason: '${entry.key} longitude',
      );
    }
  });
}
