import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart'
    show MapboxOptions;

import '../info_bar/route_info_bar.dart';
import '../map/city_coordinates.dart';
import '../map/map_screen.dart';
import '../places/place_models.dart';
import 'recommendation_bottom_sheet.dart';
import 'recommendation_card.dart';
import 'recommendation_detour_data.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  const token = String.fromEnvironment('ACCESS_TOKEN');

  if (token.isNotEmpty) {
    MapboxOptions.setAccessToken(token);
  }

  runApp(const RecommendationPreviewApp());
}

class RecommendationPreviewApp extends StatelessWidget {
  const RecommendationPreviewApp({super.key});

  static const Color _primaryColor = Color(0xFF234638);
  static const Color _secondaryColor = Color(0xFF64766B);

  static const _previewPhotoUrl = String.fromEnvironment('PREVIEW_PHOTO_URL');

  static PlaceRecommendation _place({
    required String id,
    required String name,
    String? description,
    String? photoUrl,
    String category = 'historical',
  }) {
    return PlaceRecommendation(
      id: id,
      name: name,
      latitude: 0,
      longitude: 0,
      category: category,
      categories: [category],
      distanceFromRouteMeters: 0,
      distanceFromStartMeters: 0,
      media: PlaceMedia(
        description: description,
        photoUrl: photoUrl,
      ),
    );
  }

  static final _places = [
    _place(
      id: '1',
      name: 'Mevlâna Müzesi',
      description: 'Konya’nın önemli tarihî ve kültürel '
          'mekânlarından biridir.',
      photoUrl: _previewPhotoUrl,
    ),
    _place(
      id: '2',
      name: 'Ihlara Vadisi',
      description: 'Doğal güzellikleri ve tarihî kaya kiliseleriyle '
          'öne çıkan bir vadidir.',
      category: 'touristic',
    ),
    _place(
      id: '3',
      name: 'Sille',
      description: 'Tarihî yapıları ve geleneksel mimarisiyle '
          'dikkat çeken bir yerleşim yeridir.',
    ),
    _place(
      id: '4',
      name: 'Çatalhöyük',
    ),
    _place(
      id: '5',
      name: 'Sultanhanı Kervansarayı',
      description: 'Selçuklu döneminden kalan tarihî bir kervansaray.',
      photoUrl: 'invalid-photo-url',
    ),
    _place(
      id: '6',
      name: 'Tuz Gölü',
      description: 'Türkiye’nin önemli doğal güzelliklerinden biri.',
      category: 'touristic',
    ),
    _place(
      id: '7',
      name: 'Karatay Medresesi',
      description: 'Selçuklu mimarisinin önemli örneklerinden biridir.',
    ),
    _place(
      id: '8',
      name: 'Alâeddin Tepesi',
      description: '',
    ),
    _place(
      id: '9',
      name: 'İnce Minareli Medrese',
      description: 'Tarihî taş işçiliği ve mimarisiyle öne çıkan bir yapı.',
    ),
    _place(
      id: '10',
      name: 'Anadolu Medeniyetleri Müzesi ve '
          'Tarihî Kültürel Eserler Sergi Alanı',
      description: 'Anadolu tarihinin farklı dönemlerine ait eserlerin '
          'sergilendiği önemli bir müzedir. Bu uzun açıklama '
          'kart bileşeninin farklı ekran boyutlarında düzgün '
          'görüntülenmesini ve metin taşmalarının önlenmesini '
          'kontrol etmek amacıyla kullanılmıştır.',
    ),
  ];

  // Sample calculation data for SCRUM-111 preview only.
  static RecommendationDetourState _ready(
    int extraMinutes,
    int extraMeters, {
    int? visitMinutes,
  }) {
    return RecommendationDetourState.ready(
      RecommendationDetourMetrics(
        totalTravelDurationSeconds: (6 * 60 + 17 + extraMinutes) * 60,
        extraDurationSeconds: extraMinutes * 60,
        extraDistanceMeters: extraMeters,
        visitDurationSeconds: visitMinutes == null ? null : visitMinutes * 60,
      ),
    );
  }

  static final _detourStates = <String, RecommendationDetourState>{
    '1': _ready(25, 18000, visitMinutes: 45),
    '2': _ready(10, 7500),
    '3': _ready(5, 3200),
    '4': const RecommendationDetourState.loading(),
    '5': _ready(15, 12000),
    '6': const RecommendationDetourState.error(),
    '7': _ready(65, 42000),
    '8': _ready(0, 0),
    '9': const RecommendationDetourState.pending(),
    '10': _ready(40, 28000, visitMinutes: 60),
  };

  @override
  Widget build(BuildContext context) {
    final sortedPlaces = sortRecommendationsByDetour(
      _places,
      _detourStates,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _primaryColor,
          primary: _primaryColor,
          onPrimary: Colors.white,
          outline: _secondaryColor,
          surface: Colors.white,
        ),
      ),
      home: Scaffold(
        backgroundColor: const Color(0xFFF5F7F3),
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
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Önizleme – Örnek hesaplama verileri',
                  style: TextStyle(
                    fontSize: 12,
                    color: _secondaryColor,
                  ),
                ),
              ),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MapScreen(
                      origin: cityCoordinates['Antalya'],
                      destination: cityCoordinates['Ankara'],
                      topPadding: 24,
                      bottomPadding: 100,
                    ),
                    RecommendationBottomSheet(
                      itemCount: sortedPlaces.length,
                      itemBuilder: (context, index) {
                        final place = sortedPlaces[index];

                        return RecommendationCard(
                          key: ValueKey(place.id),
                          place: place,
                          detourState: _detourStates[place.id] ??
                              const RecommendationDetourState.pending(),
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
}
