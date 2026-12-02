import 'package:create_route/app/create_route_app.dart';
import 'package:create_route/features/city_selection/city_selection_screen.dart';
import 'package:create_route/features/map/city_coordinates.dart';
import 'package:create_route/features/map/map_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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

  testWidgets('splash leads to city selection, which opens the map', (
    tester,
  ) async {
    await tester.pumpWidget(const CreateRouteApp());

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

    await tester.tap(find.text('Rota Oluştur'));
    await tester.pumpAndSettle();

    final mapScreen = tester.widget<MapScreen>(find.byType(MapScreen));
    expect(mapScreen.origin, cityCoordinates['Adana']);
    expect(mapScreen.destination, cityCoordinates['Ankara']);
  });
}
