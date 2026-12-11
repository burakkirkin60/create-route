import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../lib/features/places/place_models.dart';
import '../../../lib/features/recommendations/recommendation_bottom_sheet.dart';
import '../../../lib/features/recommendations/recommendation_card.dart';

PlaceRecommendation createPlace({
  String id = '1',
  String name = 'Mevlâna Müzesi',
  String? description,
  String? photoUrl,
}) {
  return PlaceRecommendation(
    id: id,
    name: name,
    latitude: 0,
    longitude: 0,
    category: 'historical',
    categories: const ['historical'],
    distanceFromRouteMeters: 0,
    distanceFromStartMeters: 0,
    media: PlaceMedia(
      description: description,
      photoUrl: photoUrl,
    ),
  );
}

Future<void> pumpCard(
  WidgetTester tester,
  PlaceRecommendation place,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: RecommendationCard(place: place),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'displays place name and description',
    (tester) async {
      await pumpCard(
        tester,
        createPlace(description: 'Tarihî bir müzedir.'),
      );

      expect(find.text('Mevlâna Müzesi'), findsOneWidget);
      expect(find.text('Tarihî bir müzedir.'), findsOneWidget);
    },
  );

  testWidgets(
    'displays placeholder when photo is missing',
    (tester) async {
      await pumpCard(tester, createPlace());

      expect(
        find.byIcon(Icons.image_not_supported_outlined),
        findsOneWidget,
      );
      expect(
        find.text('Fotoğraf bulunamadı'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'displays fallback when description is missing',
    (tester) async {
      await pumpCard(tester, createPlace());

      expect(
        find.text('Bu mekân için açıklama bulunmamaktadır.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'handles empty and whitespace media fields',
    (tester) async {
      await pumpCard(
        tester,
        createPlace(
          description: '   ',
          photoUrl: '   ',
        ),
      );

      expect(find.text('Fotoğraf bulunamadı'), findsOneWidget);

      expect(
        find.text('Bu mekân için açıklama bulunmamaktadır.'),
        findsOneWidget,
      );

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'handles invalid photo URL without crashing',
    (tester) async {
      await pumpCard(
        tester,
        createPlace(photoUrl: 'invalid-photo-url'),
      );

      expect(find.text('Fotoğraf bulunamadı'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'uses network image and handles failed image requests',
    (tester) async {
      const url = 'https://example.com/place.jpg';

      await pumpCard(
        tester,
        createPlace(photoUrl: url),
      );

      final image = tester.widget<Image>(
        find.byType(Image),
      );

      expect(image.image, isA<NetworkImage>());
      expect((image.image as NetworkImage).url, url);

      await tester.pumpAndSettle();

      expect(find.text('Fotoğraf bulunamadı'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'supports Dev4 API response model',
    (tester) async {
      final place = PlaceRecommendation.fromJson({
        'id': 'api-1',
        'name': 'Aspendos',
        'latitude': 36.9,
        'longitude': 31.1,
        'category': 'historical',
        'categories': ['historical'],
        'distanceFromRouteMeters': 100,
        'distanceFromStartMeters': 5000,
        'description': 'Antik tiyatro.',
      });

      await pumpCard(tester, place);

      expect(find.text('Aspendos'), findsOneWidget);
      expect(find.text('Antik tiyatro.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'handles long text on small screens',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final longName = List.filled(
        20,
        'Uzun mekân adı',
      ).join(' ');

      final longDescription = List.filled(
        40,
        'Bu uzun bir açıklamadır.',
      ).join(' ');

      await pumpCard(
        tester,
        createPlace(
          name: longName,
          description: longDescription,
        ),
      );

      final name = tester.widget<Text>(
        find.text(longName),
      );

      final description = tester.widget<Text>(
        find.text(longDescription),
      );

      expect(name.maxLines, 2);
      expect(name.overflow, TextOverflow.ellipsis);
      expect(description.maxLines, 3);
      expect(description.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'displays scrollable cards inside bottom sheet',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RecommendationBottomSheet(
              itemCount: 8,
              itemBuilder: (context, index) {
                return RecommendationCard(
                  place: createPlace(
                    id: '$index',
                    name: 'Mekân ${index + 1}',
                    description: 'Örnek açıklama',
                  ),
                );
              },
            ),
          ),
        ),
      );

      final header = find.byKey(
        const Key('recommendation_panel_toggle'),
      );

      await tester.tap(header);
      await tester.pumpAndSettle();

      expect(find.text('Mekân 1'), findsOneWidget);

      await tester.drag(
        header,
        const Offset(0, -500),
      );

      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Mekân 8'),
        220,
        scrollable: find.byType(Scrollable),
        maxScrolls: 30,
      );

      await tester.pumpAndSettle();

      expect(find.text('Mekân 8'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
