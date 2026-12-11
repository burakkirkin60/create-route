import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:create_route/features/info_bar/route_info_bar.dart';

Widget buildTestApp({
  double width = 360,
  double textScale = 1,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: width,
                child: const RouteInfoBar(
                  distance: '550.0 km',
                  duration: '6 sa 17 dk',
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

void main() {
  testWidgets('displays distance and duration labels', (tester) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.text('Toplam mesafe'), findsOneWidget);
    expect(find.text('Tahmini süre'), findsOneWidget);
  });

  testWidgets('displays sample route values', (tester) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.text('550.0 km'), findsOneWidget);
    expect(find.text('6 sa 17 dk'), findsOneWidget);
  });

  testWidgets('displays values side by side on normal screens', (tester) async {
    await tester.pumpWidget(buildTestApp());

    final distance = tester.getCenter(find.text('550.0 km'));
    final duration = tester.getCenter(find.text('6 sa 17 dk'));

    expect(distance.dx, lessThan(duration.dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('displays values vertically on narrow screens', (tester) async {
    await tester.pumpWidget(buildTestApp(width: 240));

    final distance = tester.getCenter(find.text('550.0 km'));
    final duration = tester.getCenter(find.text('6 sa 17 dk'));

    expect(distance.dy, lessThan(duration.dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('supports large text without layout errors', (tester) async {
    await tester.pumpWidget(buildTestApp(textScale: 2));

    expect(find.text('550.0 km'), findsOneWidget);
    expect(find.text('6 sa 17 dk'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
