import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/routing/route_models.dart';
import 'package:create_route/features/info_bar/route_info_bar_data.dart';

RouteResult sampleRoute({
  int distance = 549983,
  int duration = 22625,
}) {
  return RouteResult(
    originCity: 'Antalya',
    destinationCity: 'Ankara',
    origin: const GeoPoint(36.8969, 30.7133),
    destination: const GeoPoint(39.9334, 32.8597),
    distanceMeters: distance,
    durationSeconds: duration,
    geometryPoints: const [
      GeoPoint(36.8969, 30.7133),
      GeoPoint(39.9334, 32.8597),
    ],
  );
}

Widget buildTestApp({
  RouteResult? result,
  bool isLoading = false,
  bool hasError = false,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: 360,
          child: RouteInfoBarData(
            result: result,
            isLoading: isLoading,
            hasError: hasError,
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('displays Dev3 route result correctly', (tester) async {
    await tester.pumpWidget(
      buildTestApp(result: sampleRoute()),
    );

    expect(find.text('550.0 km'), findsOneWidget);
    expect(find.text('6 sa 17 dk'), findsOneWidget);
  });

  testWidgets('converts meters to kilometers', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        result: sampleRoute(distance: 125500),
      ),
    );

    expect(find.text('125.5 km'), findsOneWidget);
  });

  testWidgets('displays hours and minutes', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        result: sampleRoute(duration: 9000),
      ),
    );

    expect(find.text('2 sa 30 dk'), findsOneWidget);
  });

  testWidgets('displays trips shorter than one hour', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        result: sampleRoute(duration: 1800),
      ),
    );

    expect(find.text('30 dk'), findsOneWidget);
  });

  testWidgets('displays loading indicator', (tester) async {
    await tester.pumpWidget(
      buildTestApp(isLoading: true),
    );

    expect(
      find.byType(CircularProgressIndicator),
      findsOneWidget,
    );
    expect(
      find.text('Rota hesaplanıyor...'),
      findsOneWidget,
    );
    expect(find.text('Toplam mesafe'), findsNothing);
  });

  testWidgets('handles missing route data', (tester) async {
    await tester.pumpWidget(buildTestApp());

    expect(
      find.text('Rota bilgileri henüz hazır değil.'),
      findsOneWidget,
    );
    expect(find.text('Toplam mesafe'), findsNothing);
  });

  testWidgets('handles route calculation errors', (tester) async {
    await tester.pumpWidget(
      buildTestApp(hasError: true),
    );

    expect(
      find.text('Rota bilgileri alınamadı.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('rejects negative distance', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        result: sampleRoute(distance: -100),
      ),
    );

    expect(
      find.text('Geçersiz rota bilgileri.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('rejects negative duration', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        result: sampleRoute(duration: -60),
      ),
    );

    expect(
      find.text('Geçersiz rota bilgileri.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('displays updated route values', (tester) async {
    await tester.pumpWidget(
      buildTestApp(result: sampleRoute()),
    );

    expect(find.text('550.0 km'), findsOneWidget);

    await tester.pumpWidget(
      buildTestApp(
        result: sampleRoute(
          distance: 600000,
          duration: 25200,
        ),
      ),
    );

    expect(find.text('600.0 km'), findsOneWidget);
    expect(find.text('7 sa 0 dk'), findsOneWidget);
    expect(find.text('550.0 km'), findsNothing);
  });

  // SCRUM-108: Route recalculation tests.

  testWidgets('preserves previous values while recalculating', (tester) async {
    await tester.pumpWidget(
      buildTestApp(result: sampleRoute()),
    );

    await tester.pumpWidget(
      buildTestApp(isLoading: true),
    );

    expect(find.text('550.0 km'), findsOneWidget);
    expect(find.text('6 sa 17 dk'), findsOneWidget);
    expect(
      find.text('Rota yeniden hesaplanıyor...'),
      findsOneWidget,
    );
    expect(
      find.byType(CircularProgressIndicator),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('updates values after successful recalculation', (tester) async {
    await tester.pumpWidget(
      buildTestApp(result: sampleRoute()),
    );

    await tester.pumpWidget(
      buildTestApp(isLoading: true),
    );

    await tester.pumpWidget(
      buildTestApp(
        result: sampleRoute(
          distance: 600000,
          duration: 25200,
        ),
      ),
    );

    expect(find.text('600.0 km'), findsOneWidget);
    expect(find.text('7 sa 0 dk'), findsOneWidget);
    expect(find.text('550.0 km'), findsNothing);
    expect(
      find.byType(CircularProgressIndicator),
      findsNothing,
    );
  });

  testWidgets('preserves previous values on recalculation failure',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(result: sampleRoute()),
    );

    await tester.pumpWidget(
      buildTestApp(isLoading: true),
    );

    await tester.pumpWidget(
      buildTestApp(hasError: true),
    );

    expect(find.text('550.0 km'), findsOneWidget);
    expect(find.text('6 sa 17 dk'), findsOneWidget);
    expect(
      find.text('Rota bilgileri alınamadı.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Önceki geçerli rota bilgileri gösteriliyor.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('preserves valid values when new data is invalid',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(result: sampleRoute()),
    );

    await tester.pumpWidget(
      buildTestApp(
        result: sampleRoute(distance: -100),
      ),
    );

    expect(find.text('550.0 km'), findsOneWidget);
    expect(find.text('6 sa 17 dk'), findsOneWidget);
    expect(
      find.text('Geçersiz rota bilgileri.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('supports multiple route updates', (tester) async {
    await tester.pumpWidget(
      buildTestApp(result: sampleRoute()),
    );

    await tester.pumpWidget(
      buildTestApp(isLoading: true),
    );

    await tester.pumpWidget(
      buildTestApp(
        result: sampleRoute(
          distance: 600000,
          duration: 25200,
        ),
      ),
    );

    await tester.pumpWidget(
      buildTestApp(isLoading: true),
    );

    expect(find.text('600.0 km'), findsOneWidget);

    await tester.pumpWidget(
      buildTestApp(
        result: sampleRoute(
          distance: 645500,
          duration: 27300,
        ),
      ),
    );

    expect(find.text('645.5 km'), findsOneWidget);
    expect(find.text('7 sa 35 dk'), findsOneWidget);
    expect(find.text('600.0 km'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('preserves latest successful result after error', (tester) async {
    await tester.pumpWidget(
      buildTestApp(result: sampleRoute()),
    );

    await tester.pumpWidget(
      buildTestApp(
        result: sampleRoute(
          distance: 600000,
          duration: 25200,
        ),
      ),
    );

    await tester.pumpWidget(
      buildTestApp(hasError: true),
    );

    expect(find.text('600.0 km'), findsOneWidget);
    expect(find.text('7 sa 0 dk'), findsOneWidget);
    expect(find.text('550.0 km'), findsNothing);
  });

  testWidgets('recovers after a failed recalculation', (tester) async {
    await tester.pumpWidget(
      buildTestApp(result: sampleRoute()),
    );

    await tester.pumpWidget(
      buildTestApp(hasError: true),
    );

    await tester.pumpWidget(
      buildTestApp(isLoading: true),
    );

    await tester.pumpWidget(
      buildTestApp(
        result: sampleRoute(
          distance: 645500,
          duration: 27300,
        ),
      ),
    );

    expect(find.text('645.5 km'), findsOneWidget);
    expect(find.text('7 sa 35 dk'), findsOneWidget);
    expect(
      find.text('Rota bilgileri alınamadı.'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('clears previous information when route is reset',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(result: sampleRoute()),
    );

    await tester.pumpWidget(buildTestApp());

    expect(find.text('550.0 km'), findsNothing);

    await tester.pumpWidget(
      buildTestApp(isLoading: true),
    );

    expect(find.text('550.0 km'), findsNothing);
    expect(
      find.text('Rota hesaplanıyor...'),
      findsOneWidget,
    );
  });
}
