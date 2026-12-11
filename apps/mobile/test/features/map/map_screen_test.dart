import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/map/map_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows a message instead of the map without a token', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MapScreen(hasAccessToken: false)),
    );

    expect(find.text(MapScreen.missingTokenMessage), findsOneWidget);
  });

  testWidgets('shows the missing-token message even with route points', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MapScreen(
          hasAccessToken: false,
          origin: GeoPoint(41.0082, 28.9784),
          destination: GeoPoint(39.9334, 32.8597),
        ),
      ),
    );

    expect(find.text(MapScreen.missingTokenMessage), findsOneWidget);
  });

  testWidgets('error view shows a message and calls onRetry', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MapLoadErrorView(onRetry: () => retries++)),
      ),
    );

    expect(find.text(MapLoadErrorView.message), findsOneWidget);

    await tester.tap(find.text(MapLoadErrorView.retryLabel));
    expect(retries, 1);
  });
}
