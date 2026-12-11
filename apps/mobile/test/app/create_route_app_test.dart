import 'package:create_route/app/create_route_app.dart';
import 'package:create_route/app/route_planner_page.dart';
import 'package:create_route/features/city_selection/city_selection_screen.dart';
import 'package:create_route/features/map/city_coordinates.dart';
import 'package:create_route/features/map/map_screen.dart';
import 'package:create_route/features/places/place_models.dart';
import 'package:create_route/features/routing/route_models.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

RouteResult _routeFor(RouteCitySelection selection) {
  final origin = cityCoordinates[selection.startCity]!;
  final destination = cityCoordinates[selection.destinationCity]!;
  return RouteResult(
    originCity: selection.startCity!,
    destinationCity: selection.destinationCity!,
    origin: origin,
    destination: destination,
    distanceMeters: 490000,
    durationSeconds: 19800,
    geometryPoints: [origin, destination],
  );
}

const _place = PlaceRecommendation(
  id: 'p1',
  name: 'Tuz Gölü',
  latitude: 38.7,
  longitude: 33.4,
  category: 'touristic',
  categories: ['natural'],
  distanceFromRouteMeters: 2000,
  distanceFromStartMeters: 250000,
  media: PlaceMedia(),
);

void main() {
  Future<void> pickCity(
    WidgetTester tester, {
    required String field,
    required String search,
    required String city,
  }) async {
    await tester.tap(find.text(field));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), search);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, city));
    await tester.pumpAndSettle();
  }

  Future<void> pickAdanaToAnkara(WidgetTester tester) async {
    // The splash screen moves on after 2 seconds.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(CitySelectionScreen), findsOneWidget);

    await pickCity(
      tester,
      field: 'Başlangıç şehri seç',
      search: 'Ada',
      city: 'Adana',
    );
    await pickCity(
      tester,
      field: 'Varış şehri seç',
      search: 'Ank',
      city: 'Ankara',
    );
  }

  testWidgets(
      'city selection calculates the route and opens the map page with '
      'route info and places', (tester) async {
    RouteCitySelection? requested;
    await tester.pumpWidget(
      CreateRouteApp(
        calculateRoute: (selection) async {
          requested = selection;
          return _routeFor(selection);
        },
        loadPlaces: (_) async => const RoutePlacesResult(
          places: [_place],
          coverageComplete: true,
          routeLengthMeters: 490000,
        ),
        loadPlaceMedia: (_) async => const PlaceMedia(),
      ),
    );

    await pickAdanaToAnkara(tester);
    await tester.tap(find.text('Rota Oluştur'));
    await tester.pumpAndSettle();

    expect(requested?.startCity, 'Adana');
    expect(requested?.destinationCity, 'Ankara');
    expect(find.byType(RoutePlannerPage), findsOneWidget);

    final mapScreen = tester.widget<MapScreen>(find.byType(MapScreen));
    expect(mapScreen.origin, cityCoordinates['Adana']);
    expect(mapScreen.destination, cityCoordinates['Ankara']);

    expect(find.text('490.0 km'), findsOneWidget);
    expect(find.text('5 sa 30 dk'), findsOneWidget);
    expect(find.text('Tuz Gölü', skipOffstage: false), findsOneWidget);

    await tester.tap(find.byKey(RoutePlannerPage.backButtonKey));
    await tester.pumpAndSettle();
    expect(find.byType(CitySelectionScreen), findsOneWidget);
  });

  testWidgets('stays on city selection and shows an error when routing fails',
      (tester) async {
    await tester.pumpWidget(
      CreateRouteApp(
        calculateRoute: (_) async => throw const RouteException('offline'),
        loadPlaces: (_) async => throw StateError('not expected'),
        loadPlaceMedia: (_) async => throw StateError('not expected'),
      ),
    );

    await pickAdanaToAnkara(tester);
    await tester.tap(find.text('Rota Oluştur'));
    await tester.pumpAndSettle();

    expect(find.byType(RoutePlannerPage), findsNothing);
    expect(find.byType(CitySelectionScreen), findsOneWidget);
    expect(
      find.text('Rota oluşturulamadı. Lütfen tekrar dene.'),
      findsOneWidget,
    );
  });
}
