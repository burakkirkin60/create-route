import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../lib/features/map/geo_point.dart';
import '../../../lib/features/places/place_models.dart';
import '../../../lib/features/routing/route_models.dart';
import '../../../lib/features/info_bar/route_info_bar_data.dart';
import '../../../lib/features/recommendations/recommendation_card.dart';
import '../../../lib/features/recommendations/recommendation_add_button.dart';
import '../../../lib/features/recommendations/recommendation_selection_controller.dart';

PlaceRecommendation createPlace(String id) {
  return PlaceRecommendation(
    id: id,
    name: 'Mekân $id',
    latitude: 37.87,
    longitude: 32.50,
    category: 'historical',
    categories: const ['historical'],
    distanceFromRouteMeters: 0,
    distanceFromStartMeters: 0,
    media: const PlaceMedia(
      description: 'Örnek mekân açıklaması.',
    ),
  );
}

RouteResult createRoute({
  int distance = 550000,
  int duration = 22620,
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
    geometryPoints: [origin, destination],
  );
}

Future<void> pumpSelection(
  WidgetTester tester,
  RecommendationSelectionController controller,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              ListenableBuilder(
                listenable: controller,
                builder: (context, child) {
                  return RouteInfoBarData(
                    result: controller.currentRoute,
                    isLoading: controller.isLoading,
                    hasError: controller.hasError,
                  );
                },
              ),
              RecommendationAddButton(
                place: createPlace('1'),
                controller: controller,
              ),
              RecommendationAddButton(
                place: createPlace('2'),
                controller: controller,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Finder addButton(String id) {
  return find.byKey(
    ValueKey('recommendation_add_$id'),
  );
}

void main() {
  testWidgets('displays add button inside recommendation card', (tester) async {
    final controller = RecommendationSelectionController(
      initialRoute: createRoute(),
      onAddPlace: (place, route) async => route,
    );

    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RecommendationCard(
              place: createPlace('1'),
              selectionController: controller,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Rotaya Ekle'), findsOneWidget);
    expect(find.text('Mekân 1'), findsOneWidget);

    expect(
      tester.widget<FilledButton>(addButton('1')).onPressed,
      isNotNull,
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('disables all add buttons while calculating', (tester) async {
    final completer = Completer<RouteResult>();

    final controller = RecommendationSelectionController(
      initialRoute: createRoute(),
      onAddPlace: (place, route) => completer.future,
    );

    addTearDown(controller.dispose);

    await pumpSelection(tester, controller);

    await tester.tap(addButton('1'));
    await tester.pump();

    expect(find.text('Rota hesaplanıyor...'), findsOneWidget);

    expect(
      tester.widget<FilledButton>(addButton('1')).onPressed,
      isNull,
    );

    expect(
      tester.widget<FilledButton>(addButton('2')).onPressed,
      isNull,
    );

    expect(find.text('550.0 km'), findsOneWidget);
    expect(find.text('6 sa 17 dk'), findsOneWidget);

    completer.complete(
      createRoute(distance: 568000, duration: 24120),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('updates Info Bar and displays success feedback', (tester) async {
    final controller = RecommendationSelectionController(
      initialRoute: createRoute(),
      onAddPlace: (place, route) async {
        return createRoute(
          distance: 568000,
          duration: 24120,
        );
      },
    );

    addTearDown(controller.dispose);

    await pumpSelection(tester, controller);

    await tester.tap(addButton('1'));
    await tester.pumpAndSettle();

    expect(find.text('568.0 km'), findsOneWidget);
    expect(find.text('6 sa 42 dk'), findsOneWidget);
    expect(find.text('Rotaya eklendi'), findsOneWidget);

    expect(
      find.text('Mekân rotaya başarıyla eklendi.'),
      findsOneWidget,
    );

    expect(
      tester.widget<FilledButton>(addButton('1')).onPressed,
      isNull,
    );

    expect(
      tester.widget<FilledButton>(addButton('2')).onPressed,
      isNotNull,
    );
  });

  testWidgets('preserves last successful route on failure and retries',
      (tester) async {
    var failSecondPlace = true;

    final controller = RecommendationSelectionController(
      initialRoute: createRoute(),
      onAddPlace: (place, route) async {
        if (place.id == '2' && failSecondPlace) {
          throw StateError('Calculation failed');
        }

        return createRoute(
          distance: route.distanceMeters + 18000,
          duration: route.durationSeconds + 1500,
        );
      },
    );

    addTearDown(controller.dispose);

    await pumpSelection(tester, controller);

    await tester.tap(addButton('1'));
    await tester.pumpAndSettle();

    expect(find.text('568.0 km'), findsOneWidget);
    expect(find.text('6 sa 42 dk'), findsOneWidget);

    await tester.tap(addButton('2'));
    await tester.pumpAndSettle();

    expect(find.text('568.0 km'), findsOneWidget);
    expect(find.text('6 sa 42 dk'), findsOneWidget);
    expect(find.text('Tekrar Dene'), findsOneWidget);

    expect(
      find.text(
        'Rota güncellenemedi. Mevcut rota bilgileri korundu.',
      ),
      findsOneWidget,
    );

    failSecondPlace = false;

    await tester.tap(addButton('2'));
    await tester.pumpAndSettle();

    expect(find.text('586.0 km'), findsOneWidget);
    expect(find.text('7 sa 7 dk'), findsOneWidget);
    expect(find.text('Tekrar Dene'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
