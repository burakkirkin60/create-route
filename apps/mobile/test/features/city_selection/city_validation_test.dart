import 'package:flutter_test/flutter_test.dart';
import 'package:create_route/features/city_selection/city_validation.dart';

void main() {
  test('Both cities are missing', () {
    expect(
      validateCitySelection(null, null),
      'Başlangıç ve varış şehirlerini seçmelisin.',
    );
  });

  test('Start city is missing', () {
    expect(
      validateCitySelection(null, 'Antalya'),
      'Başlangıç şehrini seçmelisin.',
    );
  });

  test('Destination city is missing', () {
    expect(validateCitySelection('Ankara', null), 'Varış şehrini seçmelisin.');
  });

  test('Start city is invalid', () {
    expect(
      validateCitySelection('London', 'Antalya'),
      'Geçerli bir başlangıç şehri seçmelisin.',
    );
  });

  test('Destination city is invalid', () {
    expect(
      validateCitySelection('Ankara', 'London'),
      'Geçerli bir varış şehri seçmelisin.',
    );
  });

  test('Start and destination cities are the same', () {
    expect(
      validateCitySelection('Ankara', 'Ankara'),
      'Başlangıç ve varış şehirleri aynı olamaz.',
    );
  });

  test('Two different valid cities pass validation', () {
    expect(validateCitySelection('Ankara', 'Antalya'), isNull);
  });
}
