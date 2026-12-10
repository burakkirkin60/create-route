import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../lib/features/places/place_models.dart';
import '../../../lib/features/recommendations/recommendation_card.dart';
import '../../../lib/features/recommendations/recommendation_detour_data.dart';
import '../../../lib/features/recommendations/recommendation_detour_section.dart';

RecommendationDetourState createReadyState({
  int? visitSeconds,
}) {
  return RecommendationDetourState.ready(
    RecommendationDetourMetrics(
      totalTravelDurationSeconds: 24120,
      extraDurationSeconds: 1500,
      extraDistanceMeters: 18000,
      visitDurationSeconds: visitSeconds,
    ),
  );
}

Future<void> pumpSection(
  WidgetTester tester,
  RecommendationDetourState state,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: RecommendationDetourSection(
              state: state,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('displays calculated route metrics', (tester) async {
    await pumpSection(
      tester,
      createReadyState(),
    );

    expect(find.text('6 sa 42 dk'), findsOneWidget);
    expect(find.text('+25 dk'), findsOneWidget);
    expect(find.text('+18.0 km'), findsOneWidget);
    expect(find.text('Ek yol süresi'), findsOneWidget);
    expect(find.text('Ek yol mesafesi'), findsOneWidget);
  });

  testWidgets('displays visit duration separately', (tester) async {
    await pumpSection(
      tester,
      createReadyState(visitSeconds: 2700),
    );

    expect(find.text('6 sa 42 dk'), findsOneWidget);
    expect(find.text('Gezi süresi: 45 dk'), findsOneWidget);
    expect(find.text('7 sa 27 dk'), findsNothing);
  });

  testWidgets('handles missing visit duration', (tester) async {
    await pumpSection(
      tester,
      createReadyState(),
    );

    expect(
      find.text('Gezi süresi: Bilgi bulunmuyor.'),
      findsOneWidget,
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('displays pending state', (tester) async {
    await pumpSection(
      tester,
      const RecommendationDetourState.pending(),
    );

    expect(
      find.text('Süre ve mesafe henüz hesaplanmadı.'),
      findsOneWidget,
    );

    expect(find.text('0 dk'), findsNothing);
    expect(find.text('0 km'), findsNothing);
  });

  testWidgets('displays loading state', (tester) async {
    await pumpSection(
      tester,
      const RecommendationDetourState.loading(),
    );

    expect(
      find.byType(CircularProgressIndicator),
      findsOneWidget,
    );

    expect(
      find.text('Ek yol süresi ve mesafesi hesaplanıyor...'),
      findsOneWidget,
    );

    expect(find.text('0 dk'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('displays calculation error', (tester) async {
    await pumpSection(
      tester,
      const RecommendationDetourState.error(),
    );

    expect(
      find.text('Süre ve mesafe bilgisi alınamadı.'),
      findsOneWidget,
    );

    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('0 dk'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('displays valid zero detour metrics', (tester) async {
    final state = RecommendationDetourState.ready(
      const RecommendationDetourMetrics(
        totalTravelDurationSeconds: 22620,
        extraDurationSeconds: 0,
        extraDistanceMeters: 0,
      ),
    );

    await pumpSection(tester, state);

    expect(find.text('6 sa 17 dk'), findsOneWidget);
    expect(find.text('0 dk'), findsOneWidget);
    expect(find.text('0 km'), findsOneWidget);
  });

  testWidgets('fits small screens and integrates into card', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const place = PlaceRecommendation(
      id: '1',
      name: 'Mevlâna Müzesi',
      latitude: 0,
      longitude: 0,
      category: 'historical',
      categories: ['historical'],
      distanceFromRouteMeters: 0,
      distanceFromStartMeters: 0,
      media: PlaceMedia(
        description: 'Tarihî bir müzedir.',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RecommendationCard(
              place: place,
              detourState: createReadyState(
                visitSeconds: 2700,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Mevlâna Müzesi'), findsOneWidget);
    expect(find.text('Tarihî bir müzedir.'), findsOneWidget);
    expect(find.text('6 sa 42 dk'), findsOneWidget);
    expect(find.text('+25 dk'), findsOneWidget);
    expect(find.text('+18.0 km'), findsOneWidget);

    expect(
      find.byType(RecommendationDetourSection),
      findsOneWidget,
    );

    expect(tester.takeException(), isNull);
  });
}
