import 'dart:async';

import 'package:create_route/app/route_planner_page.dart';
import 'package:create_route/app/state/route_planner_controller.dart';
import 'package:create_route/app/state/route_planner_scope.dart';
import 'package:create_route/features/city_selection/city_selection_screen.dart';
import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/map/map_place_marker.dart';
import 'package:create_route/features/map/map_screen.dart';
import 'package:create_route/features/map/map_waypoint_marker.dart';
import 'package:create_route/features/places/place_models.dart';
import 'package:create_route/features/recommendations/recommendation_add_button.dart';
import 'package:create_route/features/recommendations/recommendation_card.dart';
import 'package:create_route/features/routing/route_models.dart';
import 'package:create_route/features/routing/waypoint_route_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const _route = RouteResult(
  originCity: 'Ankara',
  destinationCity: 'Antalya',
  origin: GeoPoint(39.93, 32.86),
  destination: GeoPoint(36.90, 30.71),
  distanceMeters: 480000,
  durationSeconds: 18000,
  geometryPoints: [GeoPoint(39.93, 32.86), GeoPoint(36.90, 30.71)],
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

Widget _app(RoutePlannerController controller) {
  return RoutePlannerScope(
    controller: controller,
    child: const MaterialApp(
      home: RoutePlannerPage(hasMapAccessToken: false),
    ),
  );
}

Future<RoutePlannerController> _plannerWith(
  RoutePlacesLoader loadPlaces, {
  PlaceMediaLoader? loadPlaceMedia,
  WaypointRouteSession? waypointSession,
}) async {
  final controller = RoutePlannerController(
    calculateRoute: (_) async => _route,
    loadPlaces: loadPlaces,
    loadPlaceMedia: loadPlaceMedia,
    waypointSession: waypointSession,
  )..updateSelection(
      const RouteCitySelection(startCity: 'Ankara', destinationCity: 'Antalya'),
    );
  await controller.calculateRoute();
  return controller;
}

void main() {
  testWidgets('passes the city names to the map for the A/B labels',
      (tester) async {
    final controller = await _plannerWith(
      (_) async => const RoutePlacesResult(
        places: [],
        coverageComplete: true,
        routeLengthMeters: 480000,
      ),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    final map = tester.widget<MapScreen>(find.byType(MapScreen));
    expect(map.originLabel, 'Ankara');
    expect(map.destinationLabel, 'Antalya');
  });

  testWidgets('shows route info and a loading message while places load',
      (tester) async {
    final places = Completer<RoutePlacesResult>();
    final controller = await _plannerWith((_) => places.future);
    addTearDown(controller.dispose);

    await tester.pumpWidget(_app(controller));

    expect(find.text('480.0 km'), findsOneWidget);
    expect(find.text('5 sa 0 dk'), findsOneWidget);

    final map = tester.widget<MapScreen>(find.byType(MapScreen));
    expect(map.origin, _route.origin);
    expect(map.destination, _route.destination);
    expect(map.routeGeometry, _route.geometryPoints);
    expect(
      find.text('Rota çevresindeki mekânlar aranıyor...', skipOffstage: false),
      findsOneWidget,
    );

    places.complete(const RoutePlacesResult(
      places: [_place],
      coverageComplete: true,
      routeLengthMeters: 480000,
    ));
    await tester.pumpAndSettle();

    expect(find.text('Aspendos', skipOffstage: false), findsOneWidget);
    // Without a waypoint session there is no add button (see SCRUM-118
    // tests below for the wired case).
    expect(find.byType(RecommendationAddButton, skipOffstage: false),
        findsNothing);
  });

  testWidgets('shows an error with retry when places fail', (tester) async {
    var attempts = 0;
    final controller = await _plannerWith((_) async {
      attempts++;
      if (attempts == 1) throw Exception('Places API error: 503');
      return const RoutePlacesResult(
        places: [_place],
        coverageComplete: true,
        routeLengthMeters: 480000,
      );
    });
    addTearDown(controller.dispose);

    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    expect(
      find.text('Mekân önerileri alınamadı.', skipOffstage: false),
      findsOneWidget,
    );

    controller.retryPlaces();
    await tester.pumpAndSettle();

    expect(find.text('Aspendos', skipOffstage: false), findsOneWidget);
    expect(attempts, 2);
  });

  testWidgets('shows empty and partial coverage messages', (tester) async {
    final controller = await _plannerWith((_) async => const RoutePlacesResult(
          places: [],
          coverageComplete: true,
          routeLengthMeters: 480000,
        ));
    addTearDown(controller.dispose);

    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();
    expect(
      find.text('Bu rota çevresinde öneri bulunamadı.', skipOffstage: false),
      findsOneWidget,
    );

    final partial = await _plannerWith((_) async => const RoutePlacesResult(
          places: [_place],
          coverageComplete: false,
          routeLengthMeters: 480000,
        ));
    addTearDown(partial.dispose);

    await tester.pumpWidget(_app(partial));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Rotanın bir kısmı taranamadı; liste eksik olabilir.',
        skipOffstage: false,
      ),
      findsOneWidget,
    );
    expect(find.text('Aspendos', skipOffstage: false), findsOneWidget);
  });

  testWidgets(
      'a failed reload keeps the old markers on the map and shows '
      'the same sheet error (SCRUM-121)', (tester) async {
    var calls = 0;
    final controller = await _plannerWith((_) async {
      if (calls++ > 0) throw Exception('Places API error: 503');
      return const RoutePlacesResult(
        places: [_place],
        coverageComplete: true,
        routeLengthMeters: 480000,
      );
    });
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();
    final markersBefore =
        tester.widget<MapScreen>(find.byType(MapScreen)).places;
    expect(markersBefore.map((m) => m.id), ['p1']);

    controller.retryPlaces();
    await tester.pumpAndSettle();

    final map = tester.widget<MapScreen>(find.byType(MapScreen));
    expect(map.places, same(markersBefore));
    expect(
      find.text('Mekân önerileri alınamadı.', skipOffstage: false),
      findsOneWidget,
    );
    expect(find.text('Tekrar dene', skipOffstage: false), findsOneWidget);
    expect(find.byType(RecommendationCard, skipOffstage: false), findsNothing);
  });

  group('markers, selection and media (SCRUM-72)', () {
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
    const selectedCard = Key('selected_place_card');

    Future<RoutePlannerController> twoPlaces(WidgetTester tester) async {
      final controller = await _plannerWith(
        (_) async => const RoutePlacesResult(
          places: [_place, second],
          coverageComplete: true,
          routeLengthMeters: 480000,
        ),
        loadPlaceMedia: (place) async =>
            PlaceMedia(description: '${place.name} antik kenti'),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(controller));
      await tester.pumpAndSettle();
      return controller;
    }

    MapScreen map(WidgetTester tester) =>
        tester.widget<MapScreen>(find.byType(MapScreen));

    testWidgets('passes every place to the map as a marker', (tester) async {
      await twoPlaces(tester);

      final markers = map(tester).places;
      expect(markers.map((marker) => marker.id), ['p1', 'p2']);
      expect(markers.last.point, const GeoPoint(36.96, 30.85));
      expect(map(tester).selectedPlaceId, isNull);
    });

    testWidgets('markers carry the place name and category (SCRUM-119)',
        (tester) async {
      await twoPlaces(tester);

      final markers = map(tester).places;
      expect(markers.map((marker) => marker.name), ['Aspendos', 'Perge']);
      expect(
        markers.map((marker) => marker.category),
        everyElement(PlaceMarkerCategory.historical),
      );
    });

    testWidgets('loads photo and description for the visible cards',
        (tester) async {
      await twoPlaces(tester);

      expect(
        find.text('Aspendos antik kenti', skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('tapping a marker selects the place and lists its card first',
        (tester) async {
      final controller = await twoPlaces(tester);

      map(tester).onPlaceTap!('p2');
      await tester.pumpAndSettle();

      expect(controller.selectedPlaceId, 'p2');
      expect(map(tester).selectedPlaceId, 'p2');
      expect(
        find.descendant(
          of: find.byKey(selectedCard, skipOffstage: false),
          matching: find.text('Perge', skipOffstage: false),
        ),
        findsOneWidget,
      );
      // The selected card is the first card in the list.
      expect(
        find.descendant(
          of: find.byType(RecommendationCard, skipOffstage: false).first,
          matching: find.text('Perge', skipOffstage: false),
        ),
        findsOneWidget,
      );
    });

    testWidgets('tapping the selected marker again clears it (SCRUM-120)',
        (tester) async {
      final controller = await twoPlaces(tester);

      map(tester).onPlaceTap!('p1');
      await tester.pumpAndSettle();
      expect(controller.selectedPlaceId, 'p1');

      map(tester).onPlaceTap!('p2');
      await tester.pumpAndSettle();
      expect(controller.selectedPlaceId, 'p2');

      map(tester).onPlaceTap!('p2');
      await tester.pumpAndSettle();
      expect(controller.selectedPlaceId, isNull);
      expect(map(tester).selectedPlaceId, isNull);
      expect(find.byKey(selectedCard, skipOffstage: false), findsNothing);
    });

    testWidgets('tapping a card highlights its marker, tapping again clears it',
        (tester) async {
      final controller = await twoPlaces(tester);

      void tapCard(String id) => tester
          .widget<GestureDetector>(
            find.byKey(Key('place_card_$id'), skipOffstage: false),
          )
          .onTap!();

      tapCard('p1');
      await tester.pumpAndSettle();
      expect(controller.selectedPlaceId, 'p1');
      expect(map(tester).selectedPlaceId, 'p1');
      expect(find.byKey(selectedCard, skipOffstage: false), findsOneWidget);

      tapCard('p1');
      await tester.pumpAndSettle();
      expect(controller.selectedPlaceId, isNull);
      expect(find.byKey(selectedCard, skipOffstage: false), findsNothing);
    });
  });

  // SCRUM-118. Adding goes through the controller's selection controller,
  // the same call the card's "Rotaya Ekle" button makes, because the button
  // sits in the collapsed sheet. The fake executor replaces the network.
  group('adding a place as a waypoint', () {
    Future<RoutePlannerController> plannerWithSession(
      PlannedRouteExecutor executePlan,
    ) async {
      final session = WaypointRouteSession(executePlan: executePlan);
      final controller = await _plannerWith(
        (_) async => const RoutePlacesResult(
          places: [_place],
          coverageComplete: true,
          routeLengthMeters: 480000,
        ),
        waypointSession: session,
      );
      addTearDown(() {
        controller.dispose();
        session.dispose();
      });
      return controller;
    }

    testWidgets('MapScreen receives the added place as the waypoint',
        (tester) async {
      final controller = await plannerWithSession(
        (plan) async => RouteResult(
          originCity: plan.originCity,
          destinationCity: plan.destinationCity,
          origin: plan.origin,
          destination: plan.destination,
          distanceMeters: 510000,
          durationSeconds: 19800,
          geometryPoints: plan.orderedCoordinates,
          waypoints: plan.waypoints,
        ),
      );
      await tester.pumpWidget(_app(controller));
      await tester.pumpAndSettle();

      expect(tester.widget<MapScreen>(find.byType(MapScreen)).waypoint, isNull);
      expect(find.byType(RecommendationAddButton, skipOffstage: false),
          findsOneWidget);

      await tester.runAsync(
        () => controller.waypointSelection!.addPlace(_place),
      );
      await tester.pumpAndSettle();

      final map = tester.widget<MapScreen>(find.byType(MapScreen));
      expect(
        map.waypoint,
        const MapWaypointMarker(
          point: GeoPoint(36.94, 31.17),
          name: 'Aspendos',
        ),
      );
      expect(map.routeGeometry, controller.route!.geometryPoints);
      expect(map.routeGeometry, hasLength(3));
      // The added place's card shows a badge instead of the add button.
      expect(find.text('Ara durak olarak eklendi', skipOffstage: false),
          findsOneWidget);
      expect(find.byType(RecommendationAddButton, skipOffstage: false),
          findsNothing);
    });

    testWidgets(
        'the added place is not also drawn as a suggestion marker '
        '(SCRUM-121)', (tester) async {
      final controller = await plannerWithSession(
        (plan) async => RouteResult(
          originCity: plan.originCity,
          destinationCity: plan.destinationCity,
          origin: plan.origin,
          destination: plan.destination,
          distanceMeters: 510000,
          durationSeconds: 19800,
          geometryPoints: plan.orderedCoordinates,
          waypoints: plan.waypoints,
        ),
      );
      await tester.pumpWidget(_app(controller));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<MapScreen>(find.byType(MapScreen))
            .places
            .map((m) => m.id),
        ['p1'],
      );

      await tester.runAsync(
        () => controller.waypointSelection!.addPlace(_place),
      );
      await tester.pumpAndSettle();

      final map = tester.widget<MapScreen>(find.byType(MapScreen));
      expect(map.waypoint?.name, 'Aspendos');
      expect(map.places, isEmpty);
      // Its card is still listed, with the waypoint badge.
      expect(find.text('Ara durak olarak eklendi', skipOffstage: false),
          findsOneWidget);
    });

    testWidgets('a failure keeps the route and shows a floating SnackBar',
        (tester) async {
      final controller = await plannerWithSession(
        (_) async => throw const RouteException('offline'),
      );
      await tester.pumpWidget(_app(controller));
      await tester.pumpAndSettle();

      await tester.runAsync(
        () => controller.waypointSelection!.addPlace(_place),
      );
      await tester.pumpAndSettle();

      final map = tester.widget<MapScreen>(find.byType(MapScreen));
      expect(map.waypoint, isNull);
      expect(map.routeGeometry, _route.geometryPoints);
      expect(
        find.text(RoutePlannerController.waypointErrorMessage),
        findsOneWidget,
      );
      final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(snackBar.behavior, SnackBarBehavior.floating);
      // The message sits above the collapsed recommendation sheet. (The
      // SnackBar widget's own box includes its margin, so the text is
      // measured instead.)
      final sheetHeaderTop = tester
          .getTopLeft(find.byKey(const Key('recommendation_panel_toggle')));
      final messageBottom = tester.getBottomLeft(
        find.text(RoutePlannerController.waypointErrorMessage),
      );
      expect(messageBottom.dy, lessThan(sheetHeaderTop.dy));
    });
  });
}
