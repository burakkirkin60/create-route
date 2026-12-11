import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:create_route/features/city_selection/city_selection_screen.dart';

Future<void> chooseCity(WidgetTester tester, String field, String city) async {
  await tester.ensureVisible(find.text(field));
  await tester.tap(find.text(field));
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextField), city);
  await tester.pumpAndSettle();

  await tester.tap(
    find.descendant(of: find.byType(ListView), matching: find.text(city)),
  );

  await tester.pumpAndSettle();
}

Future<void> pressRouteButton(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Rota Oluştur'));
  await tester.tap(find.text('Rota Oluştur'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Route request is blocked when both cities are missing', (
    tester,
  ) async {
    int requestCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: CitySelectionScreen(
          onRouteRequested: (_) async {
            requestCount++;
          },
        ),
      ),
    );

    await pressRouteButton(tester);

    expect(
      find.text('Başlangıç ve varış şehirlerini seçmelisin.'),
      findsOneWidget,
    );

    expect(requestCount, 0);
  });

  testWidgets('Missing start city displays a warning', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CitySelectionScreen()));

    await chooseCity(tester, 'Nereye', 'Antalya');
    await pressRouteButton(tester);

    expect(find.text('Başlangıç şehrini seçmelisin.'), findsOneWidget);
  });

  testWidgets('Missing destination city displays a warning', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CitySelectionScreen()));

    await chooseCity(tester, 'Nereden', 'Ankara');
    await pressRouteButton(tester);

    expect(find.text('Varış şehrini seçmelisin.'), findsOneWidget);
  });

  testWidgets('Same city selection blocks route creation', (tester) async {
    int requestCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: CitySelectionScreen(
          onRouteRequested: (_) async {
            requestCount++;
          },
        ),
      ),
    );

    await chooseCity(tester, 'Nereden', 'Ankara');
    await chooseCity(tester, 'Nereye', 'Ankara');
    await pressRouteButton(tester);

    expect(
      find.text('Başlangıç ve varış şehirleri aynı olamaz.'),
      findsOneWidget,
    );

    expect(requestCount, 0);
  });

  testWidgets('Correcting city selection removes the error', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CitySelectionScreen()));

    await chooseCity(tester, 'Nereden', 'Ankara');
    await chooseCity(tester, 'Nereye', 'Ankara');

    expect(
      find.text('Başlangıç ve varış şehirleri aynı olamaz.'),
      findsOneWidget,
    );

    await chooseCity(tester, 'Nereye', 'Antalya');

    expect(
      find.text('Başlangıç ve varış şehirleri aynı olamaz.'),
      findsNothing,
    );
  });

  testWidgets('Valid cities trigger the route request', (tester) async {
    RouteCitySelection? requestedRoute;
    int requestCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: CitySelectionScreen(
          onRouteRequested: (selection) async {
            requestedRoute = selection;
            requestCount++;
          },
        ),
      ),
    );

    await chooseCity(tester, 'Nereden', 'Ankara');
    await chooseCity(tester, 'Nereye', 'Antalya');
    await pressRouteButton(tester);

    expect(requestCount, 1);
    expect(requestedRoute?.startCity, 'Ankara');
    expect(requestedRoute?.destinationCity, 'Antalya');
  });

  testWidgets('Selected cities can be cleared independently', (tester) async {
    RouteCitySelection? selection;

    await tester.pumpWidget(
      MaterialApp(
        home: CitySelectionScreen(
          onSelectionChanged: (value) {
            selection = value;
          },
        ),
      ),
    );

    await chooseCity(tester, 'Nereden', 'Ankara');
    await chooseCity(tester, 'Nereye', 'Antalya');

    await tester.tap(find.byTooltip('Nereden seçimini temizle'));
    await tester.pumpAndSettle();

    expect(selection?.startCity, isNull);
    expect(selection?.destinationCity, 'Antalya');
    expect(find.text('Başlangıç şehri seç'), findsOneWidget);

    await tester.tap(find.byTooltip('Nereye seçimini temizle'));
    await tester.pumpAndSettle();

    expect(selection?.destinationCity, isNull);
    expect(find.text('Varış şehri seç'), findsOneWidget);
  });
}
