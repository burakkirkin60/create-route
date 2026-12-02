import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../core/config/mapbox_config.dart';

/// Minimal sample screen that shows a Mapbox map centered on Türkiye.
///
/// Not wired into the app navigation yet; see SCRUM-29.
class MapScreen extends StatelessWidget {
  const MapScreen({super.key, this.hasAccessToken = hasMapboxAccessToken});

  /// Whether a Mapbox token is available. Defaults to the build-time value;
  /// exposed so tests can check both states.
  final bool hasAccessToken;

  static const missingTokenMessage = 'Mapbox access token is missing.\n'
      'Run the app with --dart-define-from-file=.env.json '
      '(see apps/mobile/README.md).';

  @override
  Widget build(BuildContext context) {
    if (!hasAccessToken) {
      return const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(missingTokenMessage, textAlign: TextAlign.center),
          ),
        ),
      );
    }

    return Scaffold(
      body: MapWidget(
        // Mapbox uses (longitude, latitude) order.
        viewport: CameraViewportState(
          center: Point(coordinates: Position(35.0, 39.0)),
          zoom: 5,
        ),
        onMapCreated: _onMapCreated,
      ),
    );
  }

  void _onMapCreated(MapboxMap map) {
    map.gestures.updateSettings(
      GesturesSettings(pinchToZoomEnabled: true, scrollEnabled: true),
    );
  }
}
