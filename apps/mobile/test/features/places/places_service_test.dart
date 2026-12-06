import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../lib/features/map/geo_point.dart';
import '../../../lib/features/routing/route_models.dart';
import '../../../lib/features/places/places_service.dart';

void main() {
  const route = RouteResult(
    originCity: 'Antalya',
    destinationCity: 'Ankara',
    origin: GeoPoint(36.8969, 30.7133),
    destination: GeoPoint(39.9334, 32.8597),
    distanceMeters: 549366,
    durationSeconds: 25000,
    geometryPoints: [
      GeoPoint(36.8969, 30.7133),
      GeoPoint(39.9334, 32.8597),
    ],
  );

  test('Sends route coordinates in GeoJSON order', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');

      expect(
        request.url.path,
        '/places/along-route',
      );

      final body = jsonDecode(request.body);

      expect(body['geometry']['type'], 'LineString');

      expect(
        body['geometry']['coordinates'],
        [
          [30.7133, 36.8969],
          [32.8597, 39.9334],
        ],
      );

      expect(body['radiusMeters'], 5000);
      expect(body['category'], 'all');

      return http.Response(
        jsonEncode({
          'places': [],
          'coverageComplete': true,
          'routeLengthMeters': 549366,
        }),
        200,
      );
    });

    addTearDown(client.close);

    final service = PlacesService(
      baseUrl: 'http://localhost:3000',
      client: client,
    );

    final result = await service.fetchForRoute(route);

    expect(result.places, isEmpty);
    expect(result.coverageComplete, isTrue);
    expect(result.routeLengthMeters, 549366);
  });

  test('Sends selected category to backend', () async {
    final client = MockClient((request) async {
      final body = jsonDecode(request.body);

      expect(body['category'], 'historical');
      expect(body['radiusMeters'], 3000);

      return http.Response(
        jsonEncode({
          'places': [],
          'coverageComplete': true,
          'routeLengthMeters': 549366,
        }),
        200,
      );
    });

    addTearDown(client.close);

    final service = PlacesService(
      baseUrl: 'http://localhost:3000',
      client: client,
    );

    await service.fetchForRoute(
      route,
      radiusMeters: 3000,
      category: 'historical',
    );
  });

  test('Handles backend errors', () async {
    final client = MockClient((request) async {
      return http.Response('Service unavailable', 503);
    });

    addTearDown(client.close);

    final service = PlacesService(
      baseUrl: 'http://localhost:3000',
      client: client,
    );

    await expectLater(
      service.fetchForRoute(route),
      throwsException,
    );
  });
}
