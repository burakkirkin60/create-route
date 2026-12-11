import 'dart:async';

import 'package:create_route/app/route_planner_page.dart';
import 'package:create_route/app/state/route_planner_controller.dart';
import 'package:create_route/app/state/route_planner_scope.dart';
import 'package:create_route/features/city_selection/city_selection_screen.dart';
import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/map/map_screen.dart';
import 'package:create_route/features/places/place_models.dart';
import 'package:create_route/features/recommendations/recommendation_add_button.dart';
import 'package:create_route/features/routing/route_models.dart';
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
  RoutePlacesLoader loadPlaces,
) async {
  final controller = RoutePlannerController(
    calculateRoute: (_) async => _route,
    loadPlaces: loadPlaces,
  )..updateSelection(
      const RouteCitySelection(startCity: 'Ankara', destinationCity: 'Antalya'),
    );
  await controller.calculateRoute();
  return controller;
}

void main() {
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
    // Adding to the route waits for waypoint routing (SCRUM-45).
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
}
