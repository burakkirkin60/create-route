
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:create_route/features/splash/splash_screen.dart';
import 'package:create_route/features/city_selection/city_selection_screen.dart';

void main() {
  const app = MaterialApp(
    home: SplashScreen(
      nextPage: CitySelectionScreen(),
    ),
  );

  testWidgets('Splash screen displays logo and title', (tester) async {
    await tester.pumpWidget(app);

    expect(find.byType(RouteLogoPainter), findsNothing);
    expect(find.text('Create Route'), findsOneWidget);
    expect(find.text('Yolun kendisi de bir keşif.'), findsOneWidget);

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint &&
            widget.painter is RouteLogoPainter,
      ),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });

  testWidgets('Splash screen navigates to city selection', (tester) async {
    await tester.pumpWidget(app);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byType(CitySelectionScreen), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('Splash screen fits a small mobile screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(app);

    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
