import 'dart:async';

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

Future<void> selectValidCities(WidgetTester tester) async {
  await chooseCity(tester, 'Nereden', 'Ankara');
  await chooseCity(tester, 'Nereye', 'Antalya');
}

Future<void> pressRouteButton(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Rota Oluştur'));
  await tester.tap(find.text('Rota Oluştur'));
  await tester.pump();
}

void main() {
  testWidgets('Loading indicator appears during route calculation', (
    tester,
  ) async {
    final completer = Completer<void>();

    await tester.pumpWidget(
      MaterialApp(
        home: CitySelectionScreen(onRouteRequested: (_) => completer.future),
      ),
    );

    await selectValidCities(tester);
    await pressRouteButton(tester);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Rota hazırlanıyor...'), findsOneWidget);

    completer.complete();
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Rota Oluştur'), findsOneWidget);
  });

  testWidgets('Multiple route requests are prevented', (tester) async {
    final completer = Completer<void>();
    int requestCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: CitySelectionScreen(
          onRouteRequested: (_) {
            requestCount++;
            return completer.future;
          },
        ),
      ),
    );

    await selectValidCities(tester);
    await tester.ensureVisible(find.text('Rota Oluştur'));

    await tester.tap(find.text('Rota Oluştur'));
    await tester.tap(find.text('Rota Oluştur'));
    await tester.pump();

    final button = find.widgetWithText(FilledButton, 'Rota hazırlanıyor...');

    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.tap(button, warnIfMissed: false);
    await tester.pump();

    expect(requestCount, 1);

    completer.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('Button becomes enabled after route calculation', (tester) async {
    final completer = Completer<void>();

    await tester.pumpWidget(
      MaterialApp(
        home: CitySelectionScreen(onRouteRequested: (_) => completer.future),
      ),
    );

    await selectValidCities(tester);
    await pressRouteButton(tester);

    completer.complete();
    await tester.pumpAndSettle();

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Rota Oluştur'),
    );

    expect(button.onPressed, isNotNull);
    expect(find.text('Rota hazırlanıyor...'), findsNothing);
  });

  testWidgets('Failed route request displays error and allows retry', (
    tester,
  ) async {
    int requestCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: CitySelectionScreen(
          onRouteRequested: (_) async {
            requestCount++;

            if (requestCount == 1) {
              throw Exception('Route request failed');
            }
          },
        ),
      ),
    );

    await selectValidCities(tester);
    await pressRouteButton(tester);
    await tester.pumpAndSettle();

    expect(
      find.text('Rota oluşturulamadı. Lütfen tekrar dene.'),
      findsOneWidget,
    );

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Rota Oluştur'), findsOneWidget);

    await pressRouteButton(tester);
    await tester.pumpAndSettle();

    expect(requestCount, 2);
  });

  testWidgets('Loading button fits a small mobile screen', (tester) async {
    final completer = Completer<void>();

    await tester.pumpWidget(
      MaterialApp(
        home: CitySelectionScreen(onRouteRequested: (_) => completer.future),
      ),
    );

    await selectValidCities(tester);

    await tester.binding.setSurfaceSize(const Size(320, 480));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpAndSettle();
    await pressRouteButton(tester);

    expect(find.text('Rota hazırlanıyor...'), findsOneWidget);
    expect(tester.takeException(), isNull);

    completer.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
