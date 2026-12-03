import 'dart:convert';
import 'dart:io';

import 'package:create_route/features/city_selection/city_selection_screen.dart';
import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/routing/route_models.dart';
import 'package:create_route/features/routing/route_parser.dart';
import 'package:create_route/features/routing/route_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseCalculateRouteResponse (SCRUM-41)', () {
    test(
        'parses Antalya -> Ankara route payload and swaps [lng, lat] to GeoPoint',
        () {
      const sampleJson = '''
      {
        "origin": {"lat": 36.8969, "lng": 30.7133},
        "destination": {"lat": 39.9334, "lng": 32.8597},
        "distanceMeters": 549983,
        "durationSeconds": 22625,
        "geometry": {
          "type": "LineString",
          "coordinates": [
            [30.7133, 36.8969],
            [31.5000, 38.2000],
            [32.8597, 39.9334]
          ]
        }
      }
      ''';

      final result = parseCalculateRouteResponse(
        responseBody: sampleJson,
        originCity: 'Antalya',
        destinationCity: 'Ankara',
        fallbackOrigin: const GeoPoint(36.8969, 30.7133),
        fallbackDestination: const GeoPoint(39.9334, 32.8597),
      );

      expect(result.originCity, 'Antalya');
      expect(result.destinationCity, 'Ankara');
      expect(result.distanceMeters, 549983);
      expect(result.durationSeconds, 22625);
      expect(result.formattedDistanceKm, '550.0 km');
      expect(result.formattedDuration, '6 sa 17 dk');
      expect(result.geometryPoints.length, 3);
      expect(result.geometryPoints.first, const GeoPoint(36.8969, 30.7133));
      expect(result.geometryPoints.last, const GeoPoint(39.9334, 32.8597));
    });

    test('throws RouteException on empty or malformed JSON without crashing',
        () {
      expect(
        () => parseCalculateRouteResponse(
          responseBody: '',
          originCity: 'Antalya',
          destinationCity: 'Ankara',
          fallbackOrigin: const GeoPoint(36.8969, 30.7133),
          fallbackDestination: const GeoPoint(39.9334, 32.8597),
        ),
        throwsA(isA<RouteException>()),
      );

      expect(
        () => parseCalculateRouteResponse(
          responseBody: '{invalid-json',
          originCity: 'Antalya',
          destinationCity: 'Ankara',
          fallbackOrigin: const GeoPoint(36.8969, 30.7133),
          fallbackDestination: const GeoPoint(39.9334, 32.8597),
        ),
        throwsA(isA<RouteException>()),
      );
    });
  });

  group('RouteService HTTP integration (SCRUM-40)', () {
    late HttpServer mockServer;
    late RouteService service;

    setUp(() async {
      mockServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      mockServer.listen((HttpRequest request) async {
        expect(request.method, 'POST');
        expect(request.uri.path, '/routes/calculate');

        final body = await utf8.decoder.bind(request).join();
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        expect(decoded['origin'], {'lat': 36.8969, 'lng': 30.7133});
        expect(decoded['destination'], {'lat': 39.9334, 'lng': 32.8597});

        request.response.statusCode = HttpStatus.ok;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'origin': decoded['origin'],
            'destination': decoded['destination'],
            'distanceMeters': 549983,
            'durationSeconds': 22625,
            'geometry': {
              'type': 'LineString',
              'coordinates': [
                [30.7133, 36.8969],
                [32.8597, 39.9334],
              ],
            },
          }),
        );
        await request.response.close();
      });

      service = RouteService(
        baseUrl: 'http://127.0.0.1:${mockServer.port}',
      );
    });

    tearDown(() async {
      service.close();
      await mockServer.close(force: true);
    });

    test('calculates route from RouteCitySelection end-to-end', () async {
      final result = await service.calculateRouteForSelection(
        const RouteCitySelection(
          startCity: 'Antalya',
          destinationCity: 'Ankara',
        ),
      );

      expect(result.distanceMeters, 549983);
      expect(result.geometryPoints, const [
        GeoPoint(36.8969, 30.7133),
        GeoPoint(39.9334, 32.8597),
      ]);
    });

    test('rejects identical origin and destination cities before network call',
        () async {
      expect(
        () => service.calculateRouteForSelection(
          const RouteCitySelection(
            startCity: 'Ankara',
            destinationCity: 'Ankara',
          ),
        ),
        throwsA(isA<RouteException>()),
      );
    });
  });
}
