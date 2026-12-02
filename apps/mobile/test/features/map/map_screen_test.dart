import 'package:create_route/features/map/map_screen.dart';
import 'package:flutter/material.dart';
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
}
