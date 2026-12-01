
import 'package:flutter_test/flutter_test.dart';
import 'package:create_route/features/city_selection/turkey_cities.dart';

void main() {
  test('City list contains 81 unique cities', () {
    expect(turkeyCities.length, 81);
    expect(turkeyCities.toSet().length, 81);
  });

  test('Empty search returns all cities', () {
    expect(searchCities('').length, 81);
  });

  test('Search matches the beginning of city names', () {
    expect(searchCities('ank'), ['Ankara']);
    expect(searchCities('ant'), ['Antalya']);
    expect(searchCities('ank'), isNot(contains('Çankırı')));
  });

  test('Search supports Turkish characters', () {
    expect(searchCities('Çan'), ['Çanakkale', 'Çankırı']);
    expect(searchCities('Şan'), ['Şanlıurfa']);
    expect(searchCities('İz'), ['İzmir']);
  });

  test('Search works without Turkish characters', () {
    expect(searchCities('sanliurfa'), ['Şanlıurfa']);
    expect(searchCities('canakkale'), ['Çanakkale']);
    expect(searchCities('igdir'), ['Iğdır']);
  });

  test('Search ignores letter case and extra spaces', () {
    expect(searchCities('ANKARA'), ['Ankara']);
    expect(searchCities('  antalya  '), ['Antalya']);
  });

  test('Unknown city returns an empty list', () {
    expect(searchCities('London'), isEmpty);
  });
}
