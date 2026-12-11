import 'dart:async';

import 'package:create_route/app/state/route_planner_controller.dart';
import 'package:create_route/features/city_selection/city_selection_screen.dart';
import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/places/place_models.dart';
import 'package:create_route/features/routing/route_models.dart';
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

    test('selectPlace selects known places and ignores unknown ids',
        () async {
      final controller = await plannerWithPlaces();

      controller.selectPlace('p2');
      expect(controller.selectedPlaceId, 'p2');
      expect(controller.selectedPlace?.name, 'Perge');

      controller.selectPlace('missing');
      expect(controller.selectedPlaceId, 'p2');

      controller.selectPlace(null);
      expect(controller.selectedPlace, isNull);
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
}
