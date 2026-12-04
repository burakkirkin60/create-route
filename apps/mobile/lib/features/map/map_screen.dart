import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../core/config/mapbox_config.dart';
import 'geo_point.dart';
import 'route_camera.dart';

/// Shows a Mapbox map. When both [origin] and [destination] are given, it
/// marks them and fits the camera so both are visible; otherwise it shows
/// the whole of Türkiye.
class MapScreen extends StatefulWidget {
  const MapScreen({
    super.key,
    this.origin,
    this.destination,
    this.topPadding = defaultTopPadding,
    this.bottomPadding = defaultBottomPadding,
    this.hasAccessToken = hasMapboxAccessToken,
  });

  /// Start point of the route, if any.
  final GeoPoint? origin;

  /// End point of the route, if any.
  final GeoPoint? destination;

  /// Space (in logical pixels) kept free at the top when fitting the route,
  /// so the future Info Bar does not cover the route points.
  final double topPadding;

  /// Space (in logical pixels) kept free at the bottom when fitting the
  /// route, so the future Bottom Sheet does not cover the route points.
  final double bottomPadding;

  /// Whether a Mapbox token is available. Defaults to the build-time value;
  /// exposed so tests can check both states.
  final bool hasAccessToken;

  /// Placeholder until the Info Bar (Dev1) has a final height.
  static const double defaultTopPadding = 120;

  /// Placeholder until the Bottom Sheet (Dev1) has a final height.
  static const double defaultBottomPadding = 220;

  /// Space kept free on the left and right when fitting the route.
  static const double sidePadding = 48;

  /// Highest zoom used when fitting the route, e.g. if both points are equal.
  static const double maxFitZoom = 12;

  static const missingTokenMessage = 'Mapbox access token is missing.\n'
      'Run the app with --dart-define-from-file=.env.json '
      '(see apps/mobile/README.md).';

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  // Created once and reused so rebuilds do not reset the camera.
  // Mapbox uses (longitude, latitude) order.
  static final _turkeyViewport = CameraViewportState(
    center: Point(coordinates: Position(35.0, 39.0)),
    zoom: 5,
  );

  MapboxMap? _map;
  bool _styleLoaded = false;
  bool _loadFailed = false;

  /// Increased on every retry so Flutter creates a fresh map widget.
  int _attempt = 0;

  GeoPoint? get _origin => widget.origin;
  GeoPoint? get _destination => widget.destination;

  @override
  Widget build(BuildContext context) {
    if (!widget.hasAccessToken) {
      return const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              MapScreen.missingTokenMessage,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    if (_loadFailed) {
      return Scaffold(body: MapLoadErrorView(onRetry: _retry));
    }

    return Scaffold(
      body: Stack(
        children: [
          MapWidget(
            key: ValueKey(_attempt),
            viewport: _turkeyViewport,
            onMapCreated: _onMapCreated,
            onStyleLoadedListener: _onStyleLoaded,
            onMapLoadErrorListener: _onMapLoadError,
          ),
          // IgnorePointer lets touches pass through to the map while loading.
          if (!_styleLoaded)
            const IgnorePointer(
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  void _onMapCreated(MapboxMap map) {
    _map = map;
    map.gestures.updateSettings(
      GesturesSettings(pinchToZoomEnabled: true, scrollEnabled: true),
    );
  }

  Future<void> _onStyleLoaded(StyleLoadedEventData data) async {
    if (!mounted) return;
    setState(() => _styleLoaded = true);

    final map = _map;
    final origin = _origin;
    final destination = _destination;
    if (map == null || origin == null || destination == null) return;

    try {
      await _addMarkers(map, origin, destination);
      await _fitCamera(map, origin, destination);
    } catch (error) {
      // The map is still usable without markers or the fitted camera.
      debugPrint('MapScreen: could not show the route points: $error');
    }
  }

  void _onMapLoadError(MapLoadingErrorEventData data) {
    // Only a style error means the map cannot be shown at all (for example,
    // no internet or an invalid token). Single tile errors are temporary and
    // the map keeps working, so they are ignored.
    if (data.type != MapLoadErrorType.STYLE || !mounted) return;
    setState(() => _loadFailed = true);
  }

  void _retry() {
    setState(() {
      _map = null;
      _styleLoaded = false;
      _loadFailed = false;
      _attempt++;
    });
  }

  Future<void> _addMarkers(
    MapboxMap map,
    GeoPoint origin,
    GeoPoint destination,
  ) async {
    final manager = await map.annotations.createCircleAnnotationManager();
    await manager.createMulti([
      _marker(origin, const Color(0xFFE7A76C)),
      _marker(destination, const Color(0xFF234638)),
    ]);
  }

  CircleAnnotationOptions _marker(GeoPoint point, Color color) {
    return CircleAnnotationOptions(
      geometry: _toMapboxPoint(point),
      circleRadius: 9,
      circleColor: color.toARGB32(),
      circleStrokeColor: Colors.white.toARGB32(),
      circleStrokeWidth: 3,
    );
  }

  Future<void> _fitCamera(
    MapboxMap map,
    GeoPoint origin,
    GeoPoint destination,
  ) async {
    final bounds = routeBoundsFor(origin, destination);
    final camera = await map.cameraForCoordinateBounds(
      CoordinateBounds(
        southwest: _toMapboxPoint(bounds.southWest),
        northeast: _toMapboxPoint(bounds.northEast),
        infiniteBounds: false,
      ),
      MbxEdgeInsets(
        top: widget.topPadding,
        left: MapScreen.sidePadding,
        bottom: widget.bottomPadding,
        right: MapScreen.sidePadding,
      ),
      null,
      null,
      MapScreen.maxFitZoom,
      null,
    );
    await map.setCamera(camera);
  }

  static Point _toMapboxPoint(GeoPoint point) {
    // Mapbox uses (longitude, latitude) order.
    return Point(coordinates: Position(point.longitude, point.latitude));
  }
}

/// Shown instead of the map when it could not be loaded.
class MapLoadErrorView extends StatelessWidget {
  const MapLoadErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  static const message = 'Harita yüklenemedi.\n'
      'İnternet bağlantını kontrol edip tekrar dene.';
  static const retryLabel = 'Tekrar dene';

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.map_outlined, size: 48),
            const SizedBox(height: 16),
            const Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text(retryLabel),
            ),
          ],
        ),
      ),
    );
  }
}
