import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:create_route/features/info_bar/route_info_bar.dart';
import 'package:create_route/features/recommendations/recommendation_bottom_sheet.dart';

const panelKey = Key('recommendation_panel_toggle');
const mapKey = Key('preview_map');

Widget buildTestApp({
  int itemCount = 30,
  VoidCallback? onMapTap,
}) {
  return MaterialApp(
    home: Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: RouteInfoBar(
                distance: '550.0 km',
                duration: '6 sa 17 dk',
              ),
            ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  GestureDetector(
                    key: mapKey,
                    behavior: HitTestBehavior.opaque,
                    onTap: onMapTap,
                    child: const ColoredBox(
                      color: Color(0xFFDCE6D0),
                    ),
                  ),
                  RecommendationBottomSheet(
                    itemCount: itemCount,
                    itemBuilder: (context, index) {
                      return SizedBox(
                        height: 72,
                        child: Card(
                          child: Center(
                            child: Text('Mekân ${index + 1}'),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('displays the collapsed recommendation panel', (tester) async {
    await tester.pumpWidget(buildTestApp());

    expect(
      find.text('Turistik mekân önerileri'),
      findsOneWidget,
    );

    final panel = tester.getRect(find.byKey(panelKey));
    final map = tester.getRect(find.byKey(mapKey));

    expect(panel.bottom, closeTo(map.bottom, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('opens and closes by tapping the header', (tester) async {
    await tester.pumpWidget(buildTestApp());

    final header = find.byKey(panelKey);
    final initialY = tester.getTopLeft(header).dy;

    await tester.tap(header);
    await tester.pumpAndSettle();

    final expandedY = tester.getTopLeft(header).dy;

    expect(expandedY, lessThan(initialY));
    expect(find.text('Mekân 1').hitTestable(), findsOneWidget);

    await tester.tap(header);
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(header).dy,
      closeTo(initialY, 2),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('expands and collapses with vertical dragging', (tester) async {
    await tester.pumpWidget(buildTestApp());

    final header = find.byKey(panelKey);
    final initialY = tester.getTopLeft(header).dy;

    await tester.drag(header, const Offset(0, -250));
    await tester.pumpAndSettle();

    final expandedY = tester.getTopLeft(header).dy;

    expect(expandedY, lessThan(initialY));

    await tester.drag(header, const Offset(0, 300));
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(header).dy,
      greaterThan(expandedY),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('supports scrolling through multiple places', (tester) async {
    await tester.pumpWidget(buildTestApp());

    await tester.drag(
      find.byKey(panelKey),
      const Offset(0, -400),
    );

    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Mekân 30'),
      180,
      scrollable: find.byType(Scrollable),
      maxScrolls: 40,
    );

    await tester.pumpAndSettle();

    expect(find.text('Mekân 30').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('displays a message when no places exist', (tester) async {
    await tester.pumpWidget(
      buildTestApp(itemCount: 0),
    );

    await tester.tap(find.byKey(panelKey));
    await tester.pumpAndSettle();

    expect(
      find.text('Uygun mekân bulunamadı.'),
      findsOneWidget,
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps info bar visible and map area interactive',
      (tester) async {
    int mapTaps = 0;

    await tester.pumpWidget(
      buildTestApp(
        onMapTap: () => mapTaps++,
      ),
    );

    final infoBarPosition = tester.getTopLeft(find.byType(RouteInfoBar));

    final mapPosition = tester.getTopLeft(find.byKey(mapKey));

    await tester.tapAt(
      mapPosition + const Offset(30, 30),
    );

    expect(mapTaps, 1);

    await tester.tap(find.byKey(panelKey));
    await tester.pumpAndSettle();

    expect(find.text('550.0 km'), findsOneWidget);
    expect(find.text('6 sa 17 dk'), findsOneWidget);

    expect(
      tester.getTopLeft(find.byType(RouteInfoBar)),
      infoBarPosition,
    );

    await tester.tapAt(
      mapPosition + const Offset(30, 30),
    );

    expect(mapTaps, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('supports smaller mobile screens', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildTestApp());

    await tester.tap(find.byKey(panelKey));
    await tester.pumpAndSettle();

    expect(
      find.text('Turistik mekân önerileri'),
      findsOneWidget,
    );

    expect(find.byType(RouteInfoBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
