import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import '../../../lib/features/map/geo_point.dart';
import '../../../lib/features/places/place_models.dart';
import '../../../lib/features/routing/route_models.dart';
import '../../../lib/features/recommendations/recommendation_selection_controller.dart';

PlaceRecommendation createPlace({
  String id = '1',
  double latitude = 37.87,
  double longitude = 32.50,
}) {
  return PlaceRecommendation(
    id: id,
    name: 'Mevlâna Müzesi',
    latitude: latitude,
    longitude: longitude,
    category: 'historical',
    categories: const ['historical'],
    distanceFromRouteMeters: 0,
    distanceFromStartMeters: 0,
    media: const PlaceMedia(),
  );
}

RouteResult createRoute({
  int distance = 550000,
  int duration = 22620,
  bool validGeometry = true,
}) {
  final origin = GeoPoint(36.89, 30.70);
  final destination = GeoPoint(39.93, 32.85);

  return RouteResult(
    originCity: 'Antalya',
    destinationCity: 'Ankara',
    origin: origin,
    destination: destination,
    distanceMeters: distance,
    durationSeconds: duration,
    geometryPoints: validGeometry ? [origin, destination] : [],
  );
}

void main() {
  test('preserves initial route and idle state', () {
    final initialRoute = createRoute();

    final controller = RecommendationSelectionController(
      initialRoute: initialRoute,
      onAddPlace: (place, route) async => route,
    );

    addTearDown(controller.dispose);

    expect(controller.currentRoute, same(initialRoute));
    expect(controller.status, RecommendationSelectionStatus.idle);
    expect(controller.isLoading, isFalse);
    expect(controller.hasError, isFalse);
  });

  test('passes correct place and route to integration callback', () async {
    final initialRoute = createRoute();

    final updatedRoute = createRoute(
      distance: 568000,
      duration: 24120,
    );

    final place = createPlace();

    final controller = RecommendationSelectionController(
      initialRoute: initialRoute,
      onAddPlace: (selectedPlace, currentRoute) async {
        expect(selectedPlace, same(place));
        expect(selectedPlace.id, '1');
        expect(selectedPlace.latitude, 37.87);
        expect(selectedPlace.longitude, 32.50);
        expect(currentRoute, same(initialRoute));

        return updatedRoute;
      },
    );

    addTearDown(controller.dispose);

    expect(await controller.addPlace(place), isTrue);
    expect(controller.currentRoute, same(updatedRoute));
    expect(controller.status, RecommendationSelectionStatus.success);
    expect(controller.isAdded(place.id), isTrue);
  });

  test('prevents adding the same place twice', () async {
    var calls = 0;

    final controller = RecommendationSelectionController(
      initialRoute: createRoute(),
      onAddPlace: (place, route) async {
        calls++;
        return route;
      },
    );

    addTearDown(controller.dispose);

    final place = createPlace();

    expect(await controller.addPlace(place), isTrue);
    expect(await controller.addPlace(place), isFalse);
    expect(calls, 1);
  });

  test('blocks concurrent requests while calculating', () async {
    final completer = Completer<RouteResult>();
    var calls = 0;

    final controller = RecommendationSelectionController(
      initialRoute: createRoute(),
      onAddPlace: (place, route) {
        calls++;
        return completer.future;
      },
    );

    addTearDown(controller.dispose);

    final place = createPlace();

    final request = controller.addPlace(place);

    expect(controller.isLoading, isTrue);
    expect(controller.isAdding(place.id), isTrue);

    expect(await controller.addPlace(place), isFalse);

    expect(
      await controller.addPlace(createPlace(id: '2')),
      isFalse,
    );

    expect(calls, 1);

    completer.complete(createRoute(distance: 568000));

    expect(await request, isTrue);
    expect(controller.isLoading, isFalse);
  });

  test('preserves route on failure and permits retry', () async {
    final initialRoute = createRoute();

    final updatedRoute = createRoute(
      distance: 568000,
      duration: 24120,
    );

    var fail = true;

    final controller = RecommendationSelectionController(
      initialRoute: initialRoute,
      onAddPlace: (place, route) async {
        if (fail) {
          throw StateError('Calculation failed');
        }

        return updatedRoute;
      },
    );

    addTearDown(controller.dispose);

    final place = createPlace();

    expect(await controller.addPlace(place), isFalse);
    expect(controller.currentRoute, same(initialRoute));
    expect(controller.hasError, isTrue);
    expect(controller.isAdded(place.id), isFalse);

    fail = false;

    expect(await controller.addPlace(place), isTrue);
    expect(controller.currentRoute, same(updatedRoute));
    expect(controller.hasError, isFalse);
  });

  test('rejects invalid place information', () async {
    var calls = 0;

    final controller = RecommendationSelectionController(
      initialRoute: createRoute(),
      onAddPlace: (place, route) async {
        calls++;
        return route;
      },
    );

    addTearDown(controller.dispose);

    final invalidPlaces = [
      createPlace(id: ''),
      createPlace(latitude: 100),
      createPlace(longitude: 200),
      createPlace(latitude: double.nan),
    ];

    for (final place in invalidPlaces) {
      expect(await controller.addPlace(place), isFalse);
      expect(controller.hasError, isTrue);
    }

    expect(calls, 0);
  });

  test('rejects invalid route results and preserves previous route', () async {
    final initialRoute = createRoute();

    final invalidRoutes = [
      createRoute(distance: -1),
      createRoute(duration: -1),
      createRoute(validGeometry: false),
    ];

    for (final invalidRoute in invalidRoutes) {
      final controller = RecommendationSelectionController(
        initialRoute: initialRoute,
        onAddPlace: (place, route) async => invalidRoute,
      );

      addTearDown(controller.dispose);

      expect(await controller.addPlace(createPlace()), isFalse);
      expect(controller.currentRoute, same(initialRoute));
      expect(controller.hasError, isTrue);
    }
  });

  test('handles disposal during an active request safely', () async {
    final completer = Completer<RouteResult>();

    final controller = RecommendationSelectionController(
      initialRoute: createRoute(),
      onAddPlace: (place, route) => completer.future,
    );

    final request = controller.addPlace(createPlace());

    controller.dispose();

    completer.complete(createRoute(distance: 568000));

    expect(await request, isFalse);
  });
}
