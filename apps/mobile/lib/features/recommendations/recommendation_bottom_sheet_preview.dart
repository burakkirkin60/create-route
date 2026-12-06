import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart'
    show MapboxOptions;

import '../info_bar/route_info_bar.dart';
import '../map/city_coordinates.dart';
import '../map/map_screen.dart';
import 'recommendation_bottom_sheet.dart';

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

  static const _places = [
    ('Mevlâna Müzesi', 'Konya'),
    ('Ihlara Vadisi', 'Aksaray'),
    ('Sille', 'Konya'),
    ('Çatalhöyük', 'Konya'),
    ('Sultanhanı', 'Aksaray'),
    ('Tuz Gölü', 'Ankara'),
    ('Karatay Medresesi', 'Konya'),
    ('Alâeddin Tepesi', 'Konya'),
    ('İnce Minareli Medrese', 'Konya'),
    ('Anadolu Medeniyetleri Müzesi', 'Ankara'),
  ];

  @override
  Widget build(BuildContext context) {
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
                      itemCount: _places.length,
                      itemBuilder: (context, index) {
                        final place = _places[index];

                        return Card(
                          margin: EdgeInsets.zero,
                          elevation: 0,
                          color: const Color(0xFFF5F7F3),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(
                              color: Color(0xFFDCE4DE),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFDCE7DF),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.account_balance_outlined,
                                    color: _primaryColor,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        place.$1,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: _primaryColor,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        place.$2,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: _secondaryColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right,
                                  color: _primaryColor,
                                ),
                              ],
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
}
