import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart'
    show MapboxOptions;

import '../map/city_coordinates.dart';
import '../map/map_screen.dart';
import 'route_info_bar.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  const token = String.fromEnvironment('ACCESS_TOKEN');

  if (token.isNotEmpty) {
    MapboxOptions.setAccessToken(token);
  }

  runApp(const InfoBarPreviewApp());
}

class InfoBarPreviewApp extends StatelessWidget {
  const InfoBarPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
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
                child: MapScreen(
                  origin: cityCoordinates['Antalya'],
                  destination: cityCoordinates['Ankara'],
                  topPadding: 24,
                  bottomPadding: 24,
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                ),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.horizontal_rule,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          color: Color(0xFF234638),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Turistik mekân önerileri',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF234638),
                            ),
                          ),
                        ),
                        Icon(Icons.keyboard_arrow_up),
                      ],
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
