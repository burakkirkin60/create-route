import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../city_selection/city_selection_screen.dart';
import '../city_selection/city_validation.dart';
import '../map/city_coordinates.dart';
import '../map/geo_point.dart';
import 'route_models.dart';
import 'route_parser.dart';
import 'waypoint_models.dart';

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
    RouteCitySelection selection, {
    Waypoint? waypoint,
  }) async {
    final validationError = validateCitySelection(
      selection.startCity,
      selection.destinationCity,
    );
    if (validationError != null) {
      throw RouteException(
        validationError,
        kind: RouteErrorKind.invalidInput,
      );
    }

    final originCity = selection.startCity!;
    final destinationCity = selection.destinationCity!;

    final origin = cityCoordinates[originCity];
    final destination = cityCoordinates[destinationCity];
    if (origin == null || destination == null) {
      throw RouteException(
        'Coordinates not found for $originCity or $destinationCity.',
        kind: RouteErrorKind.invalidInput,
      );
    }

    final RouteWaypointPlan plan;
    try {
      plan = RouteWaypointPlan(
        originCity: originCity,
        destinationCity: destinationCity,
        origin: origin,
        destination: destination,
        waypoints: waypoint == null ? const <Waypoint>[] : <Waypoint>[waypoint],
      );
    } on WaypointValidationException catch (error) {
      throw RouteException(
        error.message,
        kind: RouteErrorKind.invalidInput,
      );
    }

    return calculateRouteWithPlan(plan);
  }

  /// Calculates a driving route between explicit [origin] and [destination] points
  /// with an optional intermediate [waypoint] (`Origin -> Waypoint -> Destination`).
  Future<RouteResult> calculateRouteByCoordinates({
    required String originCity,
    required String destinationCity,
    required GeoPoint origin,
    required GeoPoint destination,
    Waypoint? waypoint,
  }) async {
    final RouteWaypointPlan plan;
    try {
      plan = RouteWaypointPlan(
        originCity: originCity,
        destinationCity: destinationCity,
        origin: origin,
        destination: destination,
        waypoints: waypoint == null ? const <Waypoint>[] : <Waypoint>[waypoint],
      );
    } on WaypointValidationException catch (error) {
      throw RouteException(
        error.message,
        kind: RouteErrorKind.invalidInput,
      );
    }

    return calculateRouteWithPlan(plan);
  }

  /// Calculates a driving route for a validated [RouteWaypointPlan].
  Future<RouteResult> calculateRouteWithPlan(RouteWaypointPlan plan) async {
    final uri = Uri.parse('$baseUrl/routes/calculate');
    final requestPayload = jsonEncode(plan.toCalculateRequestJson());

    try {
      final request = await _httpClient.postUrl(uri).timeout(timeout);
      request.headers.contentType = ContentType.json;
      request.write(requestPayload);

      final response = await request.close().timeout(timeout);
      final responseBody =
          await response.transform(utf8.decoder).join().timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _mapHttpFailure(response.statusCode, responseBody);
      }

      return parseCalculateRouteResponse(
        responseBody: responseBody,
        originCity: plan.originCity,
        destinationCity: plan.destinationCity,
        fallbackOrigin: plan.origin,
        fallbackDestination: plan.destination,
        fallbackWaypoints: plan.waypoints,
      );
    } on RouteException {
      rethrow;
    } on TimeoutException {
      throw const RouteException(
        'Routing request timed out.',
        kind: RouteErrorKind.timeout,
      );
    } on SocketException catch (error) {
      throw RouteException(
        'Network error while connecting to server: $error',
        kind: RouteErrorKind.network,
      );
    }
  }

  RouteException _mapHttpFailure(int statusCode, String responseBody) {
    final extractedMessage = _extractErrorMessage(responseBody);
    switch (statusCode) {
      case 400:
        return RouteException(
          extractedMessage ?? 'Invalid route parameters.',
          kind: RouteErrorKind.invalidInput,
          statusCode: statusCode,
        );
      case 401:
      case 403:
        return RouteException(
          extractedMessage ?? 'Routing service authorization failed.',
          kind: RouteErrorKind.unauthorized,
          statusCode: statusCode,
        );
      case 422:
        return RouteException(
          extractedMessage ??
              'No drivable route found through the selected waypoint.',
          kind: RouteErrorKind.noRouteFound,
          statusCode: statusCode,
        );
      case 429:
        return RouteException(
          extractedMessage ??
              'Too many routing requests. Please try again shortly.',
          kind: RouteErrorKind.rateLimited,
          statusCode: statusCode,
        );
      case 504:
        return RouteException(
          extractedMessage ?? 'Routing provider timed out.',
          kind: RouteErrorKind.timeout,
          statusCode: statusCode,
        );
      default:
        return RouteException(
          extractedMessage ?? 'Routing API failed with HTTP $statusCode.',
          kind: RouteErrorKind.serverError,
          statusCode: statusCode,
        );
    }
  }

  String? _extractErrorMessage(String responseBody) {
    if (responseBody.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is Map<String, dynamic>) {
        final message = decoded['message'];
        if (message is String && message.trim().isNotEmpty) {
          return message;
        }
        if (message is List && message.isNotEmpty) {
          return message.join(', ');
        }
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  void close() {
    _httpClient.close(force: true);
  }
}
