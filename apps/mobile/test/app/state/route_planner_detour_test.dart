import 'dart:async';
import 'package:create_route/features/routing/waypoint_route_session.dart';
import 'package:create_route/app/state/route_planner_controller.dart';
import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/places/place_models.dart';
import 'package:create_route/features/recommendations/recommendation_detour_data.dart';
import 'package:create_route/features/routing/route_models.dart';
import 'package:flutter_test/flutter_test.dart';

const origin = GeoPoint(39.9334, 32.8597);
const destination = GeoPoint(39.8468, 33.5153);

const baseline = RouteResult(
  originCity: 'Ankara',
  destinationCity: 'Kırıkkale',
  origin: origin,
  destination: destination,
  distanceMeters: 80000,
  durationSeconds: 3600,
  geometryPoints: [origin, destination],
);

PlaceRecommendation createPlace(int index) {
  return PlaceRecommendation(
    id: 'place-$index',
    name: 'Place $index',
    latitude: 39.90,
    longitude: 33.10,
    category: 'historical',
    categories: const [],
    distanceFromRouteMeters: index * 100,
    distanceFromStartMeters: index * 1000,
    media: const PlaceMedia(),
  );
}

RecommendationDetourState ready(int extraSeconds) {
  return RecommendationDetourState.ready(
    RecommendationDetourMetrics(
      totalTravelDurationSeconds: 3600 + extraSeconds,
      extraDurationSeconds: extraSeconds,
      extraDistanceMeters: 2000,
    ),
  );
}

RoutePlannerController createController({
  required PlaceDetourLoader loader,
  int placeCount = 3,
}) {
  final controller = RoutePlannerController(
    calculateRoute: (_) async => baseline,
    loadPlaces: (_) async => RoutePlacesResult(
      places: List.generate(placeCount, createPlace),
      coverageComplete: true,
      routeLengthMeters: 80000,
    ),
    loadPlaceDetours: loader,
  );

  addTearDown(controller.dispose);

  return controller;
}

void main() {
  test('Ranks recommendations by additional driving duration', () async {
    final controller = createController(
      loader: ({
        required baselineRoute,
        required places,
      }) async =>
          {
        'place-0': ready(900),
        'place-1': ready(300),
        'place-2': ready(600),
      },
    );

    await controller.calculateRoute();
    await pumpEventQueue();

    expect(
      controller.rankedPlaces.map((place) => place.id),
      ['place-1', 'place-2', 'place-0'],
    );

    expect(
      controller.places.map((place) => place.id),
      ['place-0', 'place-1', 'place-2'],
    );
  });

  test('Shows loading state while detours are calculated', () async {
    final pending = Completer<Map<String, RecommendationDetourState>>();

    final controller = createController(
      loader: ({
        required baselineRoute,
        required places,
      }) =>
          pending.future,
    );

    await controller.calculateRoute();
    await pumpEventQueue();

    expect(
      controller.detourStateFor('place-0').status,
      RecommendationDetourStatus.loading,
    );

    pending.complete({
      'place-0': ready(300),
      'place-1': ready(600),
      'place-2': ready(900),
    });

    await pumpEventQueue();

    expect(
      controller.detourStateFor('place-0').status,
      RecommendationDetourStatus.ready,
    );
  });

  test('Keeps all places but calculates only 10 candidates', () async {
    var candidateCount = 0;

    final controller = createController(
      placeCount: 79,
      loader: ({
        required baselineRoute,
        required places,
      }) async {
        candidateCount = places.length;

        return {
          for (final place in places) place.id: ready(300),
        };
      },
    );

    await controller.calculateRoute();
    await pumpEventQueue();

    expect(candidateCount, 10);
    expect(controller.places.length, 79);
    expect(controller.rankedPlaces.length, 79);

    expect(
      controller.detourStateFor('place-0').status,
      RecommendationDetourStatus.ready,
    );

    expect(
      controller.detourStateFor('place-78').status,
      RecommendationDetourStatus.pending,
    );
  });

  test('Moves failed detour calculations after successful ones', () async {
    final controller = createController(
      loader: ({
        required baselineRoute,
        required places,
      }) async =>
          {
        'place-0': const RecommendationDetourState.error(),
        'place-1': ready(600),
        'place-2': ready(300),
      },
    );

    await controller.calculateRoute();
    await pumpEventQueue();

    expect(
      controller.rankedPlaces.map((place) => place.id),
      ['place-2', 'place-1', 'place-0'],
    );

    expect(controller.places.length, 3);
  });

  test('Preserves original order when extra durations are equal', () async {
    final controller = createController(
      loader: ({
        required baselineRoute,
        required places,
      }) async =>
          {
        'place-0': ready(300),
        'place-1': ready(300),
        'place-2': ready(300),
      },
    );

    await controller.calculateRoute();
    await pumpEventQueue();

    expect(
      controller.rankedPlaces.map((place) => place.id),
      ['place-0', 'place-1', 'place-2'],
    );
  });

  test('Ignores outdated detour results after a new route', () async {
    final first = Completer<Map<String, RecommendationDetourState>>();

    final second = Completer<Map<String, RecommendationDetourState>>();

    var calls = 0;

    final controller = createController(
      loader: ({
        required baselineRoute,
        required places,
      }) {
        calls++;
        return calls == 1 ? first.future : second.future;
      },
    );

    await controller.calculateRoute();
    await pumpEventQueue();

    await controller.calculateRoute();
    await pumpEventQueue();

    second.complete({
      'place-0': ready(300),
    });

    await pumpEventQueue();

    first.complete({
      'place-0': ready(900),
    });

    await pumpEventQueue();

    expect(
      controller.detourStateFor('place-0').metrics?.extraDurationSeconds,
      300,
    );
  });

  test('Preserves places when detour service fails', () async {
    final controller = createController(
      loader: ({
        required baselineRoute,
        required places,
      }) async {
        throw Exception('Routing service unavailable');
      },
    );

    await controller.calculateRoute();
    await pumpEventQueue();

    expect(controller.places.length, 3);
    expect(controller.placesStatus, LoadStatus.success);

    expect(
      controller.detourStateFor('place-0').status,
      RecommendationDetourStatus.error,
    );
  });
  test('Does not calculate detours when no places are found', () async {
    var calls = 0;

    final controller = createController(
      placeCount: 0,
      loader: ({
        required baselineRoute,
        required places,
      }) async {
        calls++;
        return {};
      },
    );

    await controller.calculateRoute();
    await pumpEventQueue();

    expect(calls, 0);
    expect(controller.places, isEmpty);
    expect(controller.rankedPlaces, isEmpty);
    expect(controller.placesStatus, LoadStatus.success);
  });

  test('Handles missing detour results safely', () async {
    final controller = createController(
      loader: ({
        required baselineRoute,
        required places,
      }) async =>
          {
        'place-0': ready(300),
      },
    );

    await controller.calculateRoute();
    await pumpEventQueue();

    expect(
      controller.detourStateFor('place-0').status,
      RecommendationDetourStatus.ready,
    );

    expect(
      controller.detourStateFor('place-1').status,
      RecommendationDetourStatus.error,
    );

    expect(
      controller.detourStateFor('place-2').status,
      RecommendationDetourStatus.error,
    );

    expect(controller.places.length, 3);
  });

  test('Recovers after a failed detour calculation', () async {
    var attempts = 0;

    final controller = createController(
      loader: ({
        required baselineRoute,
        required places,
      }) async {
        attempts++;

        if (attempts == 1) {
          throw Exception('Temporary routing failure');
        }

        return {
          for (final place in places) place.id: ready(300),
        };
      },
    );

    await controller.calculateRoute();
    await pumpEventQueue();

    expect(
      controller.detourStateFor('place-0').status,
      RecommendationDetourStatus.error,
    );

    await controller.retryPlaces();
    await pumpEventQueue();

    expect(attempts, 2);

    expect(
      controller.detourStateFor('place-0').status,
      RecommendationDetourStatus.ready,
    );

    expect(controller.places.length, 3);
  });

  test('Ignores outdated detour results after retry', () async {
    final first = Completer<Map<String, RecommendationDetourState>>();

    final second = Completer<Map<String, RecommendationDetourState>>();

    var calls = 0;

    final controller = createController(
      loader: ({
        required baselineRoute,
        required places,
      }) {
        calls++;
        return calls == 1 ? first.future : second.future;
      },
    );

    await controller.calculateRoute();
    await pumpEventQueue();

    await controller.retryPlaces();
    await pumpEventQueue();

    second.complete({
      'place-0': ready(300),
    });

    await pumpEventQueue();

    first.complete({
      'place-0': ready(1200),
    });

    await pumpEventQueue();

    expect(
      controller.detourStateFor('place-0').metrics?.extraDurationSeconds,
      300,
    );
  });
  test('Uses original baseline after adding a waypoint', () async {
    final requestedRoutes = <RouteResult>[];

    final session = WaypointRouteSession(
      executePlan: (plan) async => RouteResult(
        originCity: plan.originCity,
        destinationCity: plan.destinationCity,
        origin: plan.origin,
        destination: plan.destination,
        distanceMeters: 85000,
        durationSeconds: 3900,
        geometryPoints: plan.orderedCoordinates,
        waypoints: plan.waypoints,
      ),
    );

    final controller = RoutePlannerController(
      calculateRoute: (_) async => baseline,
      loadPlaces: (_) async => RoutePlacesResult(
        places: [createPlace(0)],
        coverageComplete: true,
        routeLengthMeters: 80000,
      ),
      waypointSession: session,
      loadPlaceDetours: ({
        required baselineRoute,
        required places,
      }) async {
        requestedRoutes.add(baselineRoute);

        return {
          for (final place in places) place.id: ready(300),
        };
      },
    );

    addTearDown(() {
      controller.dispose();
      session.dispose();
    });

    await controller.calculateRoute();
    await pumpEventQueue();

    final added =
        await controller.waypointSelection!.addPlace(controller.places.first);

    expect(added, isTrue);
    expect(controller.route!.durationSeconds, 3900);

    await controller.retryPlaces();
    await pumpEventQueue();

    expect(requestedRoutes.length, 2);
    expect(requestedRoutes.first, same(baseline));
    expect(requestedRoutes.last, same(baseline));

    expect(
      controller.detourStateFor('place-0').metrics?.extraDurationSeconds,
      300,
    );
  });
  test('Cancels detour calculations on route changes and retry', () async {
    var cancellations = 0;

    final controller = RoutePlannerController(
      calculateRoute: (_) async => baseline,
      loadPlaces: (_) async => RoutePlacesResult(
        places: [createPlace(0)],
        coverageComplete: true,
        routeLengthMeters: 80000,
      ),
      loadPlaceDetours: ({
        required baselineRoute,
        required places,
      }) async =>
          {
        'place-0': ready(300),
      },
      cancelPlaceDetours: () {
        cancellations++;
      },
    );

    try {
      await controller.calculateRoute();
      await pumpEventQueue();

      expect(cancellations, 1);

      await controller.retryPlaces();
      await pumpEventQueue();

      expect(cancellations, 2);

      await controller.calculateRoute();
      await pumpEventQueue();

      expect(cancellations, 3);
    } finally {
      controller.dispose();
    }

    expect(cancellations, 4);
  });
}
