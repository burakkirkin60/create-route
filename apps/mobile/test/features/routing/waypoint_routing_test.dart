import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/places/place_models.dart';
import 'package:create_route/features/recommendations/recommendation_detour_data.dart';
import 'package:create_route/features/recommendations/recommendation_selection_controller.dart';
import 'package:create_route/features/routing/detour_calculator.dart';
import 'package:create_route/features/routing/route_models.dart';
import 'package:create_route/features/routing/route_service.dart';
import 'package:create_route/features/routing/waypoint_models.dart';
import 'package:create_route/features/routing/waypoint_route_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const antalya = GeoPoint(36.8969, 30.7133);
  const ankara = GeoPoint(39.9334, 32.8597);

  const pamukkalePlace = PlaceRecommendation(
    id: 'place_pamukkale',
    name: 'Pamukkale Travertenleri',
    latitude: 37.9204,
    longitude: 29.1211,
    category: 'touristic',
    categories: ['touristic', 'natural'],
    distanceFromRouteMeters: 42000,
    distanceFromStartMeters: 230000,
    media: PlaceMedia(),
  );

  const saldaPlace = PlaceRecommendation(
    id: 'place_salda',
    name: 'Salda Golu',
    latitude: 37.5478,
    longitude: 29.6744,
    category: 'touristic',
    categories: ['touristic', 'natural'],
    distanceFromRouteMeters: 18000,
    distanceFromStartMeters: 155000,
    media: PlaceMedia(),
  );

  RouteResult buildBaselineRoute() {
    return const RouteResult(
      originCity: 'Antalya',
      destinationCity: 'Ankara',
      origin: antalya,
      destination: ankara,
      distanceMeters: 550000,
      durationSeconds: 22620,
      geometryPoints: [antalya, ankara],
    );
  }

  group('RouteService waypoint calculation (SCRUM-45)', () {
    test(
        'sends A -> Waypoint -> B request and parses Antalya -> Pamukkale -> Ankara route',
        () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      Map<String, dynamic>? capturedRequest;
      server.listen((HttpRequest request) async {
        final body = await utf8.decoder.bind(request).join();
        capturedRequest = jsonDecode(body) as Map<String, dynamic>;

        request.response.statusCode = 200;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'origin': {
              'lat': antalya.latitude,
              'lng': antalya.longitude,
            },
            'destination': {
              'lat': ankara.latitude,
              'lng': ankara.longitude,
            },
            'waypoints': [
              {
                'id': pamukkalePlace.id,
                'name': pamukkalePlace.name,
                'lat': pamukkalePlace.latitude,
                'lng': pamukkalePlace.longitude,
              },
            ],
            'distanceMeters': 684200,
            'durationSeconds': 28440,
            'geometry': {
              'type': 'LineString',
              'coordinates': [
                [antalya.longitude, antalya.latitude],
                [pamukkalePlace.longitude, pamukkalePlace.latitude],
                [ankara.longitude, ankara.latitude],
              ],
            },
          }),
        );
        await request.response.close();
      });

      final service = RouteService(
        baseUrl: 'http://127.0.0.1:${server.port}',
      );
      addTearDown(service.close);

      final pamukkale = Waypoint.fromPlaceRecommendation(
        pamukkalePlace,
        visitDurationMinutes: 90,
      );

      final result = await service.calculateRouteByCoordinates(
        originCity: 'Antalya',
        destinationCity: 'Ankara',
        origin: antalya,
        destination: ankara,
        waypoint: pamukkale,
      );

      expect(capturedRequest, isNotNull);
      expect((capturedRequest!['waypoints'] as List).length, 1);
      expect(result.hasWaypoint, isTrue);
      expect(result.activeWaypoint?.id, 'place_pamukkale');
      expect(result.activeWaypoint?.visitDurationMinutes, 90);
      expect(result.distanceMeters, 684200);
      expect(result.durationSeconds, 28440);
      expect(result.geometryPoints, [
        antalya,
        const GeoPoint(37.9204, 29.1211),
        ankara,
      ]);
    });

    test(
        'rejects invalid origin/destination coordinates without sending HTTP requests',
        () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      var requestCount = 0;
      server.listen((HttpRequest request) async {
        requestCount += 1;
        await request.response.close();
      });

      final service = RouteService(
        baseUrl: 'http://127.0.0.1:${server.port}',
      );
      addTearDown(service.close);

      await expectLater(
        () => service.calculateRouteByCoordinates(
          originCity: 'Antalya',
          destinationCity: 'Ankara',
          origin: const GeoPoint(95.0, 30.7133),
          destination: ankara,
        ),
        throwsA(
          isA<RouteException>()
              .having((e) => e.kind, 'kind', RouteErrorKind.invalidInput),
        ),
      );

      expect(requestCount, 0);
    });

    test(
        'maps HTTP 422 no-route and 429 rate-limit responses to typed RouteException',
        () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      var nextStatus = 422;
      server.listen((HttpRequest request) async {
        await utf8.decoder.bind(request).join();
        request.response.statusCode = nextStatus;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({'message': 'No drivable route found.'}),
        );
        await request.response.close();
      });

      final service = RouteService(
        baseUrl: 'http://127.0.0.1:${server.port}',
      );
      addTearDown(service.close);

      final waypoint = Waypoint.fromPlaceRecommendation(pamukkalePlace);

      await expectLater(
        () => service.calculateRouteByCoordinates(
          originCity: 'Antalya',
          destinationCity: 'Ankara',
          origin: antalya,
          destination: ankara,
          waypoint: waypoint,
        ),
        throwsA(
          isA<RouteException>()
              .having((e) => e.kind, 'kind', RouteErrorKind.noRouteFound),
        ),
      );

      nextStatus = 429;
      await expectLater(
        () => service.calculateRouteByCoordinates(
          originCity: 'Antalya',
          destinationCity: 'Ankara',
          origin: antalya,
          destination: ankara,
          waypoint: waypoint,
        ),
        throwsA(
          isA<RouteException>()
              .having((e) => e.kind, 'kind', RouteErrorKind.rateLimited),
        ),
      );
    });
  });

  group('DetourCalculator and Dev1 sorting integration (SCRUM-46)', () {
    test('computes extra duration/distance and keeps visit duration separate',
        () {
      const calculator = DetourCalculator();
      final baseline = buildBaselineRoute();
      final pamukkale = Waypoint.fromPlaceRecommendation(
        pamukkalePlace,
        visitDurationMinutes: 90,
      );

      final detourRoute = RouteResult(
        originCity: 'Antalya',
        destinationCity: 'Ankara',
        origin: antalya,
        destination: ankara,
        distanceMeters: 684200,
        durationSeconds: 28440,
        geometryPoints: [antalya, pamukkale.coordinate, ankara],
        waypoints: [pamukkale],
      );

      final comparison = calculator.compare(
        waypoint: pamukkale,
        baselineRoute: baseline,
        detourRoute: detourRoute,
      );

      expect(comparison.extraDistanceMeters, 134200);
      expect(comparison.extraDurationSeconds, 5820);
      expect(comparison.formattedExtraDistance, '+134.2 km');
      expect(comparison.formattedExtraDuration, '+1 sa 37 dk');
      expect(comparison.visitDurationSeconds, 5400);

      final metrics = comparison.toRecommendationDetourMetrics();
      expect(metrics.totalTravelDurationSeconds, 28440);
      expect(metrics.extraDurationSeconds, 5820);
      expect(metrics.visitDurationSeconds, 5400);
      expect(metrics.isValid, isTrue);
    });

    test(
        'evaluates multiple places and ranks them ascending by extra driving duration',
        () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((HttpRequest request) async {
        final body = await utf8.decoder.bind(request).join();
        final payload = jsonDecode(body) as Map<String, dynamic>;
        final waypoints = payload['waypoints'] as List<dynamic>;
        final wpId = (waypoints.first as Map<String, dynamic>)['id'] as String;

        final isSalda = wpId == saldaPlace.id;
        request.response.statusCode = 200;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'origin': payload['origin'],
            'destination': payload['destination'],
            'waypoints': waypoints,
            'distanceMeters': isSalda ? 585000 : 684200,
            'durationSeconds': isSalda ? 24420 : 28440,
            'geometry': {
              'type': 'LineString',
              'coordinates': [
                [antalya.longitude, antalya.latitude],
                [ankara.longitude, ankara.latitude],
              ],
            },
          }),
        );
        await request.response.close();
      });

      final service = RouteService(
        baseUrl: 'http://127.0.0.1:${server.port}',
      );
      addTearDown(service.close);

      const calculator = DetourCalculator();
      final baseline = buildBaselineRoute();
      final places = [pamukkalePlace, saldaPlace];

      final states = await calculator.evaluatePlaces(
        baselineRoute: baseline,
        places: places,
        routeService: service,
        visitDurationMinutesByPlaceId: {
          pamukkalePlace.id: 90,
          saldaPlace.id: 45,
        },
      );

      expect(
          states[pamukkalePlace.id]?.status, RecommendationDetourStatus.ready);
      expect(states[saldaPlace.id]?.status, RecommendationDetourStatus.ready);

      final ranked = calculator.rankPlacesByExtraDuration(
        places: places,
        detourStates: states,
      );

      expect(ranked.map((p) => p.id).toList(), [
        saldaPlace.id,
        pamukkalePlace.id,
      ]);
    });
  });

  group(
      'WaypointRouteSession error preservation, retry & Dev1 bridge (SCRUM-47)',
      () {
    test('preserves previous valid route on failure and recovers on retry',
        () async {
      final baseline = buildBaselineRoute();
      final salda = Waypoint.fromPlaceRecommendation(saldaPlace);
      final pamukkale = Waypoint.fromPlaceRecommendation(pamukkalePlace);

      final saldaRoute = RouteResult(
        originCity: 'Antalya',
        destinationCity: 'Ankara',
        origin: antalya,
        destination: ankara,
        distanceMeters: 585000,
        durationSeconds: 24420,
        geometryPoints: [antalya, salda.coordinate, ankara],
        waypoints: [salda],
      );

      final pamukkaleRoute = RouteResult(
        originCity: 'Antalya',
        destinationCity: 'Ankara',
        origin: antalya,
        destination: ankara,
        distanceMeters: 684200,
        durationSeconds: 28440,
        geometryPoints: [antalya, pamukkale.coordinate, ankara],
        waypoints: [pamukkale],
      );

      var shouldFail = false;
      final session = WaypointRouteSession(
        executePlan: (RouteWaypointPlan plan) async {
          if (shouldFail) {
            throw const RouteException(
              'No route found',
              kind: RouteErrorKind.noRouteFound,
            );
          }
          if (plan.activeWaypoint?.id == pamukkale.id) {
            return pamukkaleRoute;
          }
          return saldaRoute;
        },
      );

      session.setBaselineRoute(baseline);
      final firstResult = await session.applyWaypoint(salda);
      expect(firstResult, saldaRoute);
      expect(session.activeRoute, saldaRoute);
      expect(session.activeWaypoint, salda);
      expect(session.hasError, isFalse);

      shouldFail = true;
      final failedResult = await session.applyWaypoint(pamukkale);
      expect(failedResult, isNull);
      expect(session.hasError, isTrue);
      expect(session.errorKind, RouteErrorKind.noRouteFound);
      expect(session.activeRoute, saldaRoute);
      expect(session.activeWaypoint, salda);

      // Retrying the same waypoint after transient failure must succeed cleanly.
      shouldFail = false;
      final retriedResult = await session.applyWaypoint(pamukkale);
      expect(retriedResult, pamukkaleRoute);
      expect(session.hasError, isFalse);
      expect(session.activeRoute, pamukkaleRoute);
      expect(session.activeWaypoint, pamukkale);
    });

    test('integrates directly with Dev1 RecommendationSelectionController',
        () async {
      final baseline = buildBaselineRoute();
      final pamukkale = Waypoint.fromPlaceRecommendation(pamukkalePlace);
      final pamukkaleRoute = RouteResult(
        originCity: 'Antalya',
        destinationCity: 'Ankara',
        origin: antalya,
        destination: ankara,
        distanceMeters: 684200,
        durationSeconds: 28440,
        geometryPoints: [antalya, pamukkale.coordinate, ankara],
        waypoints: [pamukkale],
      );

      final session = WaypointRouteSession(
        executePlan: (RouteWaypointPlan plan) async => pamukkaleRoute,
      );

      final selectionController = RecommendationSelectionController(
        initialRoute: baseline,
        onAddPlace: session.recalculateForPlace,
      );
      addTearDown(selectionController.dispose);

      final added = await selectionController.addPlace(pamukkalePlace);
      expect(added, isTrue);
      expect(selectionController.isAdded(pamukkalePlace.id), isTrue);
      expect(selectionController.currentRoute, pamukkaleRoute);
      expect(session.activeWaypoint?.id, pamukkalePlace.id);
    });

    test(
        'deduplicates identical concurrent requests and ignores stale older responses',
        () async {
      final baseline = buildBaselineRoute();
      final salda = Waypoint.fromPlaceRecommendation(saldaPlace);
      final pamukkale = Waypoint.fromPlaceRecommendation(pamukkalePlace);

      final saldaCompleter = Completer<RouteResult>();
      final pamukkaleCompleter = Completer<RouteResult>();
      var executionCount = 0;

      final session = WaypointRouteSession(
        executePlan: (RouteWaypointPlan plan) {
          executionCount += 1;
          if (plan.activeWaypoint?.id == salda.id) {
            return saldaCompleter.future;
          }
          return pamukkaleCompleter.future;
        },
      );

      session.setBaselineRoute(baseline);

      final f1 = session.applyWaypoint(salda);
      final f2 = session.applyWaypoint(salda);
      expect(executionCount, 1);

      final f3 = session.applyWaypoint(pamukkale);
      expect(executionCount, 2);

      final pamukkaleRoute = RouteResult(
        originCity: 'Antalya',
        destinationCity: 'Ankara',
        origin: antalya,
        destination: ankara,
        distanceMeters: 684200,
        durationSeconds: 28440,
        geometryPoints: [antalya, pamukkale.coordinate, ankara],
        waypoints: [pamukkale],
      );
      pamukkaleCompleter.complete(pamukkaleRoute);
      expect(await f3, pamukkaleRoute);

      saldaCompleter.complete(
        RouteResult(
          originCity: 'Antalya',
          destinationCity: 'Ankara',
          origin: antalya,
          destination: ankara,
          distanceMeters: 585000,
          durationSeconds: 24420,
          geometryPoints: [antalya, salda.coordinate, ankara],
          waypoints: [salda],
        ),
      );
      await Future.wait([f1, f2]);

      expect(session.activeWaypoint, pamukkale);
      expect(session.activeRoute, pamukkaleRoute);
      expect(session.isCalculating, isFalse);
    });

    test('clears active waypoint and restores baseline route', () async {
      final baseline = buildBaselineRoute();
      final salda = Waypoint.fromPlaceRecommendation(saldaPlace);

      final session = WaypointRouteSession(
        executePlan: (RouteWaypointPlan plan) async => RouteResult(
          originCity: 'Antalya',
          destinationCity: 'Ankara',
          origin: antalya,
          destination: ankara,
          distanceMeters: 585000,
          durationSeconds: 24420,
          geometryPoints: [antalya, salda.coordinate, ankara],
          waypoints: [salda],
        ),
      );

      session.setBaselineRoute(baseline);
      await session.applyWaypoint(salda);
      expect(session.activeWaypoint, salda);

      session.clearWaypoint();
      expect(session.activeWaypoint, isNull);
      expect(session.activeRoute, baseline);
      expect(session.activeDetourComparison, isNull);
    });
  });
}
