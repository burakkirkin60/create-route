import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:create_route/features/city_selection/city_selection_screen.dart';

void main() {
  testWidgets('Both city selection fields are displayed',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: CitySelectionScreen()),
    );

    expect(find.text('Nereden'), findsOneWidget);
    expect(find.text('Nereye'), findsOneWidget);
    expect(find.text('Başlangıç şehri seç'), findsOneWidget);
    expect(find.text('Varış şehri seç'), findsOneWidget);
  });

  testWidgets('City picker displays 81 cities',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: CitySelectionScreen()),
    );

    await tester.tap(find.text('Nereden'));
    await tester.pumpAndSettle();

    expect(find.text('81 şehir bulundu'), findsOneWidget);
  });

  testWidgets('User can search for a city',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: CitySelectionScreen()),
    );

    await tester.tap(find.text('Nereden'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'ank');
    await tester.pumpAndSettle();

    expect(find.text('Ankara'), findsOneWidget);
    expect(find.text('Çankırı'), findsNothing);
    expect(find.text('1 şehir bulundu'), findsOneWidget);
  });

  testWidgets('User can select two cities and access their data',
      (tester) async {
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

    await tester.tap(find.text('Nereden'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'ank');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ankara'));
    await tester.pumpAndSettle();

    expect(selection?.startCity, 'Ankara');

    await tester.tap(find.text('Nereye'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'ant');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Antalya'));
    await tester.pumpAndSettle();

    expect(find.text('Ankara'), findsOneWidget);
    expect(find.text('Antalya'), findsOneWidget);

    expect(selection?.startCity, 'Ankara');
    expect(selection?.destinationCity, 'Antalya');
  });

  testWidgets('Unknown city displays an informative message',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: CitySelectionScreen()),
    );

    await tester.tap(find.text('Nereden'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'London');
    await tester.pumpAndSettle();

    expect(
      find.text('Aramana uygun şehir bulunamadı.'),
      findsOneWidget,
    );
  });

  testWidgets('City selection fits a small mobile screen',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(home: CitySelectionScreen()),
    );

    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Nereden'));
    await tester.tap(find.text('Nereden'));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
