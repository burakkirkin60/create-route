import 'package:material_ui/material_ui.dart';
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

class InfoBarPreviewApp extends StatefulWidget {
  const InfoBarPreviewApp({super.key});

  @override
  State<InfoBarPreviewApp> createState() => _InfoBarPreviewAppState();
}

class _InfoBarPreviewAppState extends State<InfoBarPreviewApp> {
  RouteResult? _result;

  bool _isLoading = false;
  bool _hasError = false;

  String _selectedStop = 'Konya';

  late final Widget _mapScreen = MapScreen(
    origin: cityCoordinates['Antalya'],
    destination: cityCoordinates['Ankara'],
    topPadding: 24,
    bottomPadding: 24,
  );

  @override
  void initState() {
    super.initState();
    _result = _sampleRoute();
  }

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

  void _addStop() {
    setState(() {
      _isLoading = true;
      _hasError = false;
      _result = null;
    });
  }

  void _completeCalculation() {
    setState(() {
      _isLoading = false;
      _hasError = false;

      if (_selectedStop == 'Konya') {
        _result = _sampleRoute(
          distance: 600000,
          duration: 25200,
        );
      } else {
        _result = _sampleRoute(
          distance: 645500,
          duration: 27300,
        );
      }
    });
  }

  void _failCalculation() {
    setState(() {
      _isLoading = false;
      _hasError = true;
      _result = null;
    });
  }

  void _reset() {
    setState(() {
      _isLoading = false;
      _hasError = false;
      _selectedStop = 'Konya';
      _result = _sampleRoute();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF234638),
          primary: const Color(0xFF234638),
          onPrimary: Colors.white,
          outline: const Color(0xFF64766B),
          surface: Colors.white,
        ),
      ),
      home: Scaffold(
        backgroundColor: const Color(0xFFF5F7F3),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: RouteInfoBarData(
                  result: _result,
                  isLoading: _isLoading,
                  hasError: _hasError,
                ),
              ),
              Expanded(child: _mapScreen),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                color: Colors.white,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'SCRUM-108 Ara Durak Testi',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF234638),
                      ),
                    ),
                    DropdownButton<String>(
                      isExpanded: true,
                      value: _selectedStop,
                      items: const [
                        DropdownMenuItem(
                          value: 'Konya',
                          child: Text(
                            'Konya - Mevlâna Müzesi',
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'Aksaray',
                          child: Text(
                            'Aksaray - Ihlara Vadisi',
                          ),
                        ),
                      ],
                      onChanged: _isLoading
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() {
                                  _selectedStop = value;
                                });
                              }
                            },
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton(
                          onPressed: _isLoading ? null : _addStop,
                          child: const Text('Ara durak ekle'),
                        ),
                        OutlinedButton(
                          onPressed: _isLoading ? _completeCalculation : null,
                          child: const Text('Başarılı'),
                        ),
                        OutlinedButton(
                          onPressed: _isLoading ? _failCalculation : null,
                          child: const Text('Başarısız'),
                        ),
                        TextButton(
                          onPressed: _reset,
                          child: const Text('Sıfırla'),
                        ),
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
