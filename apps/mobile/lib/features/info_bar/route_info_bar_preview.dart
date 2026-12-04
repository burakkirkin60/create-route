import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart'
    show MapboxOptions;

import '../map/city_coordinates.dart';
import '../map/geo_point.dart';
import '../map/map_screen.dart';
import '../routing/route_models.dart';
import 'route_info_bar_data.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  const token = String.fromEnvironment('ACCESS_TOKEN');

  if (token.isNotEmpty) {
    MapboxOptions.setAccessToken(token);
  }

  runApp(const InfoBarPreviewApp());
}

enum PreviewState {
  success,
  loading,
  error,
  empty,
  invalid,
  updated,
}

class InfoBarPreviewApp extends StatefulWidget {
  const InfoBarPreviewApp({super.key});

  @override
  State<InfoBarPreviewApp> createState() => _InfoBarPreviewAppState();
}

class _InfoBarPreviewAppState extends State<InfoBarPreviewApp> {
  PreviewState _state = PreviewState.success;

  RouteResult _sampleRoute({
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

  RouteResult? get _result {
    switch (_state) {
      case PreviewState.success:
        return _sampleRoute();
      case PreviewState.updated:
        return _sampleRoute(
          distance: 600000,
          duration: 25200,
        );
      case PreviewState.invalid:
        return _sampleRoute(distance: -100);
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFFF5F7F3),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: RouteInfoBarData(
                  result: _result,
                  isLoading: _state == PreviewState.loading,
                  hasError: _state == PreviewState.error,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: DropdownButton<PreviewState>(
                  isExpanded: true,
                  value: _state,
                  items: const [
                    DropdownMenuItem(
                      value: PreviewState.success,
                      child: Text('Test: Başarılı veri'),
                    ),
                    DropdownMenuItem(
                      value: PreviewState.loading,
                      child: Text('Test: Yükleniyor'),
                    ),
                    DropdownMenuItem(
                      value: PreviewState.error,
                      child: Text('Test: API hatası'),
                    ),
                    DropdownMenuItem(
                      value: PreviewState.empty,
                      child: Text('Test: Veri yok'),
                    ),
                    DropdownMenuItem(
                      value: PreviewState.invalid,
                      child: Text('Test: Geçersiz veri'),
                    ),
                    DropdownMenuItem(
                      value: PreviewState.updated,
                      child: Text('Test: Güncellenen rota'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _state = value);
                    }
                  },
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
                color: Colors.white,
                child: const Row(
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
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF234638),
                        ),
                      ),
                    ),
                    Icon(Icons.keyboard_arrow_up),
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
