import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../city_selection/city_selection_screen.dart';
import '../city_selection/city_validation.dart';
import '../map/city_coordinates.dart';
import '../map/geo_point.dart';
import 'route_models.dart';
import 'route_parser.dart';

/// Client service that requests calculated routes from the NestJS backend
/// (`POST /routes/calculate`), keeping all Mapbox routing secrets server-side.
class RouteService {
  RouteService({
    String? baseUrl,
    HttpClient? httpClient,
    this.timeout = const Duration(seconds: 12),
  })  : baseUrl = baseUrl ?? defaultBaseUrl,
        _httpClient = httpClient ?? HttpClient();

  /// Uses `10.0.2.2` on Android emulators to reach host `127.0.0.1:3000`.
  static String get defaultBaseUrl {
    if (!Platform.isAndroid) {
      return 'http://127.0.0.1:3000';
    }
    return 'http://10.0.2.2:3000';
  }

  final String baseUrl;
  final Duration timeout;
  final HttpClient _httpClient;

  /// Calculates a driving route for a validated [RouteCitySelection].
  Future<RouteResult> calculateRouteForSelection(
    RouteCitySelection selection,
  ) async {
    final validationError = validateCitySelection(
      selection.startCity,
      selection.destinationCity,
    );
    if (validationError != null) {
      throw RouteException(validationError);
    }

    final originCity = selection.startCity!;
    final destinationCity = selection.destinationCity!;

    final origin = cityCoordinates[originCity];
    final destination = cityCoordinates[destinationCity];
    if (origin == null || destination == null) {
      throw RouteException(
        'Coordinates not found for $originCity or $destinationCity.',
      );
    }

    return calculateRouteByCoordinates(
      originCity: originCity,
      destinationCity: destinationCity,
      origin: origin,
      destination: destination,
    );
  }

  /// Calculates a driving route between explicit [origin] and [destination] points.
  Future<RouteResult> calculateRouteByCoordinates({
    required String originCity,
    required String destinationCity,
    required GeoPoint origin,
    required GeoPoint destination,
  }) async {
    final uri = Uri.parse('$baseUrl/routes/calculate');
    final requestPayload = jsonEncode({
      'origin': {'lat': origin.latitude, 'lng': origin.longitude},
      'destination': {
        'lat': destination.latitude,
        'lng': destination.longitude,
      },
    });

    try {
      final request = await _httpClient.postUrl(uri).timeout(timeout);
      request.headers.contentType = ContentType.json;
      request.write(requestPayload);

      final response = await request.close().timeout(timeout);
      final responseBody =
          await response.transform(utf8.decoder).join().timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw RouteException(
          'Routing API failed with HTTP ${response.statusCode}: $responseBody',
        );
      }

      return parseCalculateRouteResponse(
        responseBody: responseBody,
        originCity: originCity,
        destinationCity: destinationCity,
        fallbackOrigin: origin,
        fallbackDestination: destination,
      );
    } on RouteException {
      rethrow;
    } on TimeoutException {
      throw const RouteException('Routing request timed out.');
    } on SocketException catch (error) {
      throw RouteException('Network error while connecting to server: $error');
    }
  }

  void close() {
    _httpClient.close(force: true);
  }
}
