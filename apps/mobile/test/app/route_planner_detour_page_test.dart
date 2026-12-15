import 'dart:async';

import 'package:create_route/app/route_planner_page.dart';
import 'package:create_route/app/state/route_planner_controller.dart';
import 'package:create_route/app/state/route_planner_scope.dart';
import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/places/place_models.dart';
import 'package:create_route/features/recommendations/recommendation_card.dart';
import 'package:create_route/features/recommendations/recommendation_detour_data.dart';
import 'package:create_route/features/routing/route_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const origin = GeoPoint(39.9334, 32.8597);
const destination = GeoPoint(39.8468, 33.5153);

const route = RouteResult(
  originCity: 'Ankara',
  destinationCity: 'Kırıkkale',
  origin: origin,
  destination: destination,
  distanceMeters: 80000,
  durationSeconds: 3600,
  geometryPoints: [origin, destination],
);

PlaceRecommendation createPlace(String id, int distance) {
  return PlaceRecommendation(
    id: id,
    name: 'Place $id',
    latitude: 39.90,
    longitude: 33.10,
    category: 'historical',
    categories: const [],
    distanceFromRouteMeters: distance,
    distanceFromStartMeters: 1000,
    media: const PlaceMedia(),
  );
}

RecommendationDetourState ready(int seconds) {
  return RecommendationDetourState.ready(
    RecommendationDetourMetrics(
      totalTravelDurationSeconds: 3600 + seconds,
      extraDurationSeconds: seconds,
      extraDistanceMeters: 2000,
    ),
  );
}

RoutePlannerController createController(PlaceDetourLoader loader) {
  final controller = RoutePlannerController(
    calculateRoute: (_) async => route,
    loadPlaces: (_) async => RoutePlacesResult(
      places: [
        createPlace('p1', 100),
        createPlace('p2', 200),
      ],
      coverageComplete: true,
      routeLengthMeters: 80000,
    ),
    loadPlaceDetours: loader,
  );

  addTearDown(controller.dispose);

  return controller;
}

Widget createApp(RoutePlannerController controller) {
  return RoutePlannerScope(
    controller: controller,
    child: const MaterialApp(
      home: RoutePlannerPage(
        hasMapAccessToken: false,
      ),
    ),
  );
}

void main() {
  testWidgets(
    'Displays calculated detour metrics and ranks cards',
    (tester) async {
      final pending = Completer<Map<String, RecommendationDetourState>>();

      final controller = createController(
        ({
          required baselineRoute,
          required places,
        }) =>
            pending.future,
      );

      await controller.calculateRoute();

      await tester.pumpWidget(createApp(controller));
      await tester.pump();

      expect(
        find.text(
          'Ek yol süresi ve mesafesi hesaplanıyor...',
          skipOffstage: false,
        ),
        findsWidgets,
      );

      pending.complete({
        'p1': ready(900),
        'p2': ready(300),
      });

      await tester.pumpAndSettle();

      final firstCard = tester.widget<RecommendationCard>(
        find
            .byType(
              RecommendationCard,
              skipOffstage: false,
            )
            .first,
      );

      expect(firstCard.place.id, 'p2');

      expect(
        firstCard.detourState.metrics?.extraDurationSeconds,
        300,
      );

      expect(
        find.text('+5 dk', skipOffstage: false),
        findsWidgets,
      );

      expect(
        find.text('+2.0 km', skipOffstage: false),
        findsWidgets,
      );

      expect(
        find.text('1 sa 5 dk', skipOffstage: false),
        findsWidgets,
      );
    },
  );

  testWidgets(
    'Displays error state without removing recommendations',
    (tester) async {
      final controller = createController(
        ({
          required baselineRoute,
          required places,
        }) async =>
            {
          'p1': const RecommendationDetourState.error(),
          'p2': const RecommendationDetourState.error(),
        },
      );

      await controller.calculateRoute();

      await tester.pumpWidget(createApp(controller));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Süre ve mesafe bilgisi alınamadı.',
          skipOffstage: false,
        ),
        findsWidgets,
      );

      expect(controller.places.length, 2);

      expect(
        find.byType(
          RecommendationCard,
          skipOffstage: false,
        ),
        findsWidgets,
      );
    },
  );
}
