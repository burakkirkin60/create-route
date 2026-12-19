import 'dart:async';

import 'package:create_route/app/state/route_planner_controller.dart';
import 'package:create_route/features/city_selection/city_selection_screen.dart';
import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/places/place_models.dart';
import 'package:create_route/features/routing/route_models.dart';
import 'package:create_route/features/routing/waypoint_models.dart';
import 'package:create_route/features/routing/waypoint_route_session.dart';
import 'package:flutter_test/flutter_test.dart';

RouteResult _route(String from, String to) => RouteResult(
      originCity: from,
      destinationCity: to,
      origin: const GeoPoint(39.93, 32.86),
      destination: const GeoPoint(36.90, 30.71),
      distanceMeters: 480000,
      durationSeconds: 18000,
      geometryPoints: const [GeoPoint(39.93, 32.86), GeoPoint(36.90, 30.71)],
    );

const _place = PlaceRecommendation(
  id: 'p1',
  name: 'Aspendos',
  latitude: 36.94,
  longitude: 31.17,
  category: 'historic',
  categories: ['heritage'],
  distanceFromRouteMeters: 1200,
  distanceFromStartMeters: 400000,
  media: PlaceMedia(),
);

const _selection = RouteCitySelection(
  startCity: 'Ankara',
  destinationCity: 'Antalya',
);

void main() {
  test('updateSelection stores the cities and notifies once', () {
    var notifications = 0;
    final controller = RoutePlannerController(
      calculateRoute: (_) async => _route('Ankara', 'Antalya'),
      loadPlaces: (_) async => const RoutePlacesResult(
        places: [],
        coverageComplete: true,
        routeLengthMeters: 0,
      ),
    )..addListener(() => notifications++);

    controller.updateSelection(_selection);
    controller.updateSelection(_selection);

    expect(controller.startCity, 'Ankara');
    expect(controller.destinationCity, 'Antalya');
    expect(notifications, 1);
  });

  test('calculateRoute passes the selection and loads places after it',
      () async {
    RouteCitySelection? requested;
    RouteResult? placesRoute;
    final placesCompleter = Completer<RoutePlacesResult>();
    final controller = RoutePlannerController(
      calculateRoute: (selection) async {
        requested = selection;
        return _route('Ankara', 'Antalya');
      },
      loadPlaces: (route) {
        placesRoute = route;
        return placesCompleter.future;
      },
    )..updateSelection(_selection);

    final route = await controller.calculateRoute();

    expect(requested?.startCity, 'Ankara');
    expect(requested?.destinationCity, 'Antalya');
    expect(route, isNotNull);
    expect(controller.route, same(route));
    expect(controller.routeStatus, LoadStatus.success);
    expect(controller.placesStatus, LoadStatus.loading);
    expect(placesRoute, same(route));

    placesCompleter.complete(const RoutePlacesResult(
      places: [_place],
      coverageComplete: false,
      routeLengthMeters: 480000,
    ));
    await pumpEventQueue();

    expect(controller.placesStatus, LoadStatus.success);
    expect(controller.places.single.id, 'p1');
    expect(controller.placesCoverageComplete, isFalse);
  });

  test('route failure sets failure status and rethrows', () async {
    final controller = RoutePlannerController(
      calculateRoute: (_) async => throw const RouteException('offline'),
      loadPlaces: (_) async => throw StateError('should not be called'),
    )..updateSelection(_selection);

    await expectLater(
      controller.calculateRoute(),
      throwsA(isA<RouteException>()),
    );
    expect(controller.routeStatus, LoadStatus.failure);
    expect(controller.route, isNull);
    expect(controller.placesStatus, LoadStatus.idle);
  });

  test('places failure keeps the route and can be retried', () async {
    var attempts = 0;
    final controller = RoutePlannerController(
      calculateRoute: (_) async => _route('Ankara', 'Antalya'),
      loadPlaces: (_) async {
        attempts++;
        if (attempts == 1) throw Exception('Places API error: 503');
        return const RoutePlacesResult(
          places: [_place],
          coverageComplete: true,
          routeLengthMeters: 480000,
        );
      },
    )..updateSelection(_selection);

    await controller.calculateRoute();
    await pumpEventQueue();

    expect(controller.routeStatus, LoadStatus.success);
    expect(controller.placesStatus, LoadStatus.failure);
    expect(controller.places, isEmpty);

    await controller.retryPlaces();

    expect(controller.placesStatus, LoadStatus.success);
    expect(controller.places, hasLength(1));
  });

  test('a newer route request ignores late answers from an older one',
      () async {
    final first = Completer<RouteResult>();
    final second = Completer<RouteResult>();
    final pending = [first, second];
    final placeRoutes = <String>[];
    final controller = RoutePlannerController(
      calculateRoute: (_) => pending.removeAt(0).future,
      loadPlaces: (route) async {
        placeRoutes.add(route.destinationCity);
        return const RoutePlacesResult(
          places: [],
          coverageComplete: true,
          routeLengthMeters: 0,
        );
      },
    )..updateSelection(_selection);

    final firstCall = controller.calculateRoute();
    final secondCall = controller.calculateRoute();

    second.complete(_route('Ankara', 'İzmir'));
    expect(await secondCall, isNotNull);
    first.complete(_route('Ankara', 'Antalya'));
    expect(await firstCall, isNull);
    await pumpEventQueue();

    expect(controller.route?.destinationCity, 'İzmir');
    expect(placeRoutes, ['İzmir']);
  });

  test('does not notify after dispose', () async {
    final completer = Completer<RouteResult>();
    final controller = RoutePlannerController(
      calculateRoute: (_) => completer.future,
      loadPlaces: (_) async => const RoutePlacesResult(
        places: [],
        coverageComplete: true,
        routeLengthMeters: 0,
      ),
    )..updateSelection(_selection);

    final call = controller.calculateRoute();
    controller.dispose();
    completer.complete(_route('Ankara', 'Antalya'));

    expect(await call, isNull);
  });

  group('place selection and media (SCRUM-72)', () {
    const second = PlaceRecommendation(
      id: 'p2',
      name: 'Perge',
      latitude: 36.96,
      longitude: 30.85,
      category: 'historic',
      categories: ['heritage'],
      distanceFromRouteMeters: 800,
      distanceFromStartMeters: 450000,
      media: PlaceMedia(),
    );

    Future<RoutePlannerController> plannerWithPlaces({
      PlaceMediaLoader? loadPlaceMedia,
    }) async {
      final controller = RoutePlannerController(
        calculateRoute: (_) async => _route('Ankara', 'Antalya'),
        loadPlaces: (_) async => const RoutePlacesResult(
          places: [_place, second],
          coverageComplete: true,
          routeLengthMeters: 480000,
        ),
        loadPlaceMedia: loadPlaceMedia,
      )..updateSelection(_selection);
      await controller.calculateRoute();
      await pumpEventQueue();
      return controller;
    }

    test('selectPlace selects known places and ignores unknown ids', () async {
      final controller = await plannerWithPlaces();

      controller.selectPlace('p2');
      expect(controller.selectedPlaceId, 'p2');
      expect(controller.selectedPlace?.name, 'Perge');

      controller.selectPlace('missing');
      expect(controller.selectedPlaceId, 'p2');

      controller.selectPlace(null);
      expect(controller.selectedPlace, isNull);
    });

    // SCRUM-121: reloading the places (retry) with a different result.
    Future<RoutePlannerController> plannerWithReloads(
      List<Object> answers,
    ) async {
      var call = 0;
      final controller = RoutePlannerController(
        calculateRoute: (_) async => _route('Ankara', 'Antalya'),
        loadPlaces: (_) async {
          final answer = answers[call++];
          if (answer is Exception) throw answer;
          return RoutePlacesResult(
            places: answer as List<PlaceRecommendation>,
            coverageComplete: true,
            routeLengthMeters: 480000,
          );
        },
      )..updateSelection(_selection);
      await controller.calculateRoute();
      await pumpEventQueue();
      return controller;
    }

    test('a reload without the selected place clears the selection', () async {
      final controller = await plannerWithReloads([
        const [_place, second],
        const [_place],
      ]);
      controller.selectPlace('p2');

      await controller.retryPlaces();

      expect(controller.places.map((place) => place.id), ['p1']);
      expect(controller.selectedPlaceId, isNull);
      expect(controller.selectedPlace, isNull);
    });

    test('a reload that still has the selected place keeps it', () async {
      final controller = await plannerWithReloads([
        const [_place, second],
        const [second],
      ]);
      controller.selectPlace('p2');

      await controller.retryPlaces();

      expect(controller.selectedPlaceId, 'p2');
    });

    test('a failed reload keeps the previous places and selection', () async {
      final controller = await plannerWithReloads([
        const [_place, second],
        Exception('Places API error: 503'),
      ]);
      controller.selectPlace('p2');

      await controller.retryPlaces();

      expect(controller.placesStatus, LoadStatus.failure);
      expect(controller.places.map((place) => place.id), ['p1', 'p2']);
      expect(controller.selectedPlaceId, 'p2');
    });

    test('a new route clears the selected place', () async {
      final controller = await plannerWithPlaces();
      controller.selectPlace('p1');

      await controller.calculateRoute();

      expect(controller.selectedPlaceId, isNull);
    });

    test('ensurePlaceMedia loads each place once and caches it', () async {
      final requested = <String>[];
      final controller = await plannerWithPlaces(
        loadPlaceMedia: (place) async {
          requested.add(place.id);
          return PlaceMedia(description: '${place.name} açıklaması');
        },
      );

      controller.ensurePlaceMedia(_place);
      expect(controller.isMediaLoading('p1'), isTrue);
      controller.ensurePlaceMedia(_place);
      await pumpEventQueue();

      expect(requested, ['p1']);
      expect(controller.isMediaLoading('p1'), isFalse);
      expect(
        controller.withLoadedMedia(_place).media.description,
        'Aspendos açıklaması',
      );
      // Places without loaded media are returned unchanged.
      expect(controller.withLoadedMedia(second), same(second));
    });

    test('a failed media request keeps the place and is not repeated',
        () async {
      var attempts = 0;
      final controller = await plannerWithPlaces(
        loadPlaceMedia: (_) async {
          attempts++;
          throw Exception('Places API error: 503');
        },
      );

      controller.ensurePlaceMedia(_place);
      await pumpEventQueue();
      controller.ensurePlaceMedia(_place);
      await pumpEventQueue();

      expect(attempts, 1);
      expect(controller.isMediaLoading('p1'), isFalse);
      expect(controller.withLoadedMedia(_place), same(_place));
    });

    test('media from an older route is ignored', () async {
      final pending = Completer<PlaceMedia>();
      final controller = await plannerWithPlaces(
        loadPlaceMedia: (_) => pending.future,
      );

      controller.ensurePlaceMedia(_place);
      await controller.calculateRoute();
      pending.complete(const PlaceMedia(description: 'eski'));
      await pumpEventQueue();

      expect(controller.withLoadedMedia(_place), same(_place));
    });
  });

  // SCRUM-118: adding a recommended place as a waypoint. The fake below
  // stands in for the network call (RouteService.calculateRouteWithPlan), so
  // Dev1's selection controller and Dev3's session run unchanged.
  group('adding a place as a waypoint', () {
    const perge = PlaceRecommendation(
      id: 'p2',
      name: 'Perge',
      latitude: 36.96,
      longitude: 30.85,
      category: 'historic',
      categories: ['heritage'],
      distanceFromRouteMeters: 900,
      distanceFromStartMeters: 420000,
      media: PlaceMedia(),
    );

    /// A route through the plan's waypoint, as the API would return it.
    RouteResult routeThrough(RouteWaypointPlan plan) => RouteResult(
          originCity: plan.originCity,
          destinationCity: plan.destinationCity,
          origin: plan.origin,
          destination: plan.destination,
          distanceMeters: 510000,
          durationSeconds: 19800,
          geometryPoints: plan.orderedCoordinates,
          waypoints: plan.waypoints,
        );

    Future<RoutePlannerController> plannerWith(
      PlannedRouteExecutor executePlan,
    ) async {
      final session = WaypointRouteSession(executePlan: executePlan);
      final controller = RoutePlannerController(
        calculateRoute: (_) async => _route('Ankara', 'Antalya'),
        loadPlaces: (_) async => const RoutePlacesResult(
          places: [_place, perge],
          coverageComplete: true,
          routeLengthMeters: 480000,
        ),
        waypointSession: session,
      )..updateSelection(_selection);
      addTearDown(() {
        controller.dispose();
        session.dispose();
      });
      await controller.calculateRoute();
      await pumpEventQueue();
      return controller;
    }

    test('has no add buttons without a waypoint session', () async {
      final controller = RoutePlannerController(
        calculateRoute: (_) async => _route('Ankara', 'Antalya'),
        loadPlaces: (_) async => const RoutePlacesResult(
          places: [],
          coverageComplete: true,
          routeLengthMeters: 0,
        ),
      )..updateSelection(_selection);
      addTearDown(controller.dispose);

      await controller.calculateRoute();

      expect(controller.waypointSelection, isNull);
      expect(controller.waypoint, isNull);
    });

    test('success replaces the route with the route through the place',
        () async {
      final plans = <RouteWaypointPlan>[];
      final controller = await plannerWith((plan) async {
        plans.add(plan);
        return routeThrough(plan);
      });
      final baseline = controller.route!;
      final firstSelection = controller.waypointSelection!;
      expect(controller.waypoint, isNull);

      final added = await firstSelection.addPlace(_place);

      expect(added, isTrue);
      // Ordered A -> place -> B.
      expect(plans.single.orderedCoordinates, [
        baseline.origin,
        const GeoPoint(36.94, 31.17),
        baseline.destination,
      ]);
      expect(controller.route, isNot(same(baseline)));
      expect(controller.route!.distanceMeters, 510000);
      expect(controller.waypoint?.id, 'p1');
      expect(controller.waypoint?.name, 'Aspendos');
      expect(controller.waypointErrorCount, 0);
      expect(controller.isAddingWaypoint, isFalse);
      // A fresh selection controller, so no place is marked "added" twice.
      expect(controller.waypointSelection, isNot(same(firstSelection)));
      expect(controller.waypointSelection!.isAdded('p1'), isFalse);
    });

    test('failure keeps the previous route and reports an error', () async {
      final controller = await plannerWith(
        (_) async => throw const RouteException(
          'offline',
          kind: RouteErrorKind.network,
        ),
      );
      final baseline = controller.route;
      final selection = controller.waypointSelection!;

      final added = await selection.addPlace(_place);

      expect(added, isFalse);
      expect(controller.route, same(baseline));
      expect(controller.waypoint, isNull);
      expect(controller.waypointErrorCount, 1);
      // The same controller stays, so its button can show "Tekrar Dene".
      expect(controller.waypointSelection, same(selection));
    });

    test('failure after an added place keeps the route through it', () async {
      var calls = 0;
      final controller = await plannerWith((plan) async {
        calls++;
        if (calls == 2) throw const RouteException('no route');
        return routeThrough(plan);
      });
      await controller.waypointSelection!.addPlace(_place);
      final withAspendos = controller.route;

      await controller.waypointSelection!.addPlace(perge);

      expect(controller.route, same(withAspendos));
      expect(controller.waypoint?.id, 'p1');
      expect(controller.waypointErrorCount, 1);
    });

    test('adding another place replaces the waypoint (v1 limit)', () async {
      final plans = <RouteWaypointPlan>[];
      final controller = await plannerWith((plan) async {
        plans.add(plan);
        return routeThrough(plan);
      });

      await controller.waypointSelection!.addPlace(_place);
      await controller.waypointSelection!.addPlace(perge);

      // The second request goes from the original A -> B route, so it
      // contains only the new place.
      expect(plans.last.waypoints.map((wp) => wp.id), ['p2']);
      expect(controller.route!.waypoints.map((wp) => wp.id), ['p2']);
      expect(controller.waypoint?.name, 'Perge');
    });

    test('shows progress while the route is recalculated', () async {
      final pending = Completer<RouteResult>();
      final controller = await plannerWith((_) => pending.future);
      final baseline = controller.route;

      final adding = controller.waypointSelection!.addPlace(_place);
      await pumpEventQueue();

      expect(controller.isAddingWaypoint, isTrue);
      expect(controller.waypointSelection!.isAdding('p1'), isTrue);
      expect(controller.route, same(baseline));

      pending.completeError(const RouteException('timeout'));
      await adding;
      expect(controller.isAddingWaypoint, isFalse);
    });

    test('a new route drops the waypoint and ignores a late answer', () async {
      final pending = Completer<RouteResult>();
      late RouteWaypointPlan requested;
      final controller = await plannerWith((plan) {
        requested = plan;
        return pending.future;
      });

      final adding = controller.waypointSelection!.addPlace(_place);
      await pumpEventQueue();

      final newRoute = await controller.calculateRoute();
      pending.complete(routeThrough(requested));
      await adding;
      await pumpEventQueue();

      expect(controller.route, same(newRoute));
      expect(controller.waypoint, isNull);
      expect(controller.waypointErrorCount, 0);
      expect(controller.waypointSelection!.isLoading, isFalse);
    });
  });
}
