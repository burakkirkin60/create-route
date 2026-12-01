import 'turkey_cities.dart';

String? validateCitySelection(String? startCity, String? destinationCity) {
  if (startCity == null && destinationCity == null) {
    return 'Başlangıç ve varış şehirlerini seçmelisin.';
  }

  if (startCity == null) {
    return 'Başlangıç şehrini seçmelisin.';
  }

  if (destinationCity == null) {
    return 'Varış şehrini seçmelisin.';
  }

  if (!turkeyCities.contains(startCity)) {
    return 'Geçerli bir başlangıç şehri seçmelisin.';
  }

  if (!turkeyCities.contains(destinationCity)) {
    return 'Geçerli bir varış şehri seçmelisin.';
  }

  if (startCity == destinationCity) {
    return 'Başlangıç ve varış şehirleri aynı olamaz.';
  }

  return null;
}
