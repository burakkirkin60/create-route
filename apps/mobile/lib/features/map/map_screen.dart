import 'package:material_ui/material_ui.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../core/config/mapbox_config.dart';
import 'geo_point.dart';
import 'map_place_marker.dart';
import 'route_camera.dart';

/// Shows a Mapbox map. When both [origin] and [destination] are given, it
/// marks them, draws [routeGeometry] between them and fits the camera so the
/// whole route is visible; otherwise it shows the whole of Türkiye.
class MapScreen extends StatefulWidget {
  const MapScreen({
    super.key,
    this.origin,
    this.destination,
    this.routeGeometry = const [],
    this.places = const [],
    this.selectedPlaceId,
    this.onPlaceTap,
    this.topPadding = defaultTopPadding,
    this.bottomPadding = defaultBottomPadding,
    this.hasAccessToken = hasMapboxAccessToken,
  });

  /// Start point of the route, if any.
  final GeoPoint? origin;

  /// End point of the route, if any.
  final GeoPoint? destination;

  /// Points of the calculated route line, drawn between [origin] and
  /// [destination] when it has at least two points.
  final List<GeoPoint> routeGeometry;

  /// Colour of the route line.
  static const Color routeLineColor = Color(0xFF234638);

  /// Tourist places shown as small markers along the route (SCRUM-72).
  final List<MapPlaceMarker> places;

  /// Id of the place to highlight; the camera moves to it when it changes.
  final String? selectedPlaceId;

  /// Called with the place id when the user taps a place marker.
  final ValueChanged<String>? onPlaceTap;

  static const Color placeMarkerColor = Color(0xFF3F7CAC);
  static const Color selectedPlaceMarkerColor = Color(0xFFD9534F);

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

  /// Minimum zoom when the camera moves to a selected place.
  static const double placeFocusZoom = 9;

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
  PolylineAnnotationManager? _lineManager;
  CircleAnnotationManager? _placeManager;
  CircleAnnotationManager? _markerManager;
  Cancelable? _placeTaps;

  /// Map updates run one after another so a redraw never interleaves with
  /// another one (deleteAll and create are asynchronous).
  Future<void> _queue = Future<void>.value();
  bool _styleLoaded = false;
  bool _loadFailed = false;

  /// Increased on every retry so Flutter creates a fresh map widget.
  int _attempt = 0;

  GeoPoint? get _origin => widget.origin;
  GeoPoint? get _destination => widget.destination;

  @override
  void didUpdateWidget(covariant MapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final routeChanged = oldWidget.origin != widget.origin ||
        oldWidget.destination != widget.destination ||
        !identical(oldWidget.routeGeometry, widget.routeGeometry);
    final selectionChanged =
        oldWidget.selectedPlaceId != widget.selectedPlaceId;

    if (routeChanged) {
      _enqueue(_showRoute);
    } else if (selectionChanged ||
        !identical(oldWidget.places, widget.places)) {
      _enqueue(() async {
        final map = _map;
        if (map == null || !_styleLoaded) return;
        await _drawPlaces(map);
        if (selectionChanged) await _focusSelectedPlace(map);
      });
    }
  }

  @override
  void dispose() {
    _placeTaps?.cancel();
    super.dispose();
  }

  void _enqueue(Future<void> Function() job) {
    _queue = _queue.then((_) => job()).catchError((Object error) {
      // The map stays usable if one update fails.
      debugPrint('MapScreen: could not update the map: $error');
    });
  }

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
    _enqueue(_showRoute);
    await _queue;
  }

  /// Draws the route line and end points and fits the camera to them.
  /// Called when the style loads and whenever the route changes.
  Future<void> _showRoute() async {
    final map = _map;
    if (map == null || !_styleLoaded) return;

    final origin = _origin;
    final destination = _destination;
    final line = widget.routeGeometry;

    try {
      await _lineManager?.deleteAll();
      await _placeManager?.deleteAll();
      await _markerManager?.deleteAll();
      if (origin == null || destination == null) return;

      // Managers are created in drawing order: route line, place markers,
      // then the start and end markers on top.
      if (line.length >= 2) {
        final lineManager = _lineManager ??=
            await map.annotations.createPolylineAnnotationManager();
        await lineManager.create(_routeLine(line));
      }

      await _drawPlaces(map);

      final markerManager = _markerManager ??=
          await map.annotations.createCircleAnnotationManager();
      await markerManager.createMulti([
        _marker(origin, const Color(0xFFE7A76C)),
        _marker(destination, const Color(0xFF234638)),
      ]);

      await _fitCamera(
        map,
        routeBoundsForPoints([origin, destination, ...line]),
      );
    } catch (error) {
      // The map is still usable without the route, markers or fitted camera.
      debugPrint('MapScreen: could not show the route: $error');
    }
  }

  void _onMapLoadError(MapLoadingErrorEventData data) {
    // Only a style error means the map cannot be shown at all (for example,
    // no internet or an invalid token). Single tile errors are temporary and
    // the map keeps working, so they are ignored.
    if (data.type != MapLoadErrorType.STYLE || !mounted) return;
    setState(() => _loadFailed = true);
  }

  /// Draws the place markers, the selected one larger and in another colour.
  Future<void> _drawPlaces(MapboxMap map) async {
    final manager = _placeManager ??= await _createPlaceManager(map);
    await manager.deleteAll();
    if (widget.places.isEmpty) return;

    final selectedId = widget.selectedPlaceId;
    final options = <CircleAnnotationOptions>[];
    MapPlaceMarker? selected;
    for (final place in widget.places) {
      if (place.id == selectedId) {
        selected = place;
      } else {
        options.add(_placeMarker(place, selected: false));
      }
    }
    // Added last so it is drawn above the other place markers.
    if (selected != null) options.add(_placeMarker(selected, selected: true));

    await manager.createMulti(options);
  }

  Future<CircleAnnotationManager> _createPlaceManager(MapboxMap map) async {
    final manager = await map.annotations.createCircleAnnotationManager();
    _placeTaps?.cancel();
    _placeTaps = manager.tapEvents(
      onTap: (annotation) {
        final placeId = annotation.customData?['placeId'];
        if (placeId is String) widget.onPlaceTap?.call(placeId);
      },
    );
    return manager;
  }

  /// Moves the camera to the selected place, zooming in a little if the map
  /// shows the whole route.
  Future<void> _focusSelectedPlace(MapboxMap map) async {
    final selectedId = widget.selectedPlaceId;
    if (selectedId == null) return;
    MapPlaceMarker? selected;
    for (final place in widget.places) {
      if (place.id == selectedId) selected = place;
    }
    if (selected == null) return;

    final state = await map.getCameraState();
    await map.easeTo(
      CameraOptions(
        center: _toMapboxPoint(selected.point),
        zoom: state.zoom < MapScreen.placeFocusZoom
            ? MapScreen.placeFocusZoom
            : state.zoom,
        padding: MbxEdgeInsets(
          top: widget.topPadding,
          left: 0,
          bottom: widget.bottomPadding,
          right: 0,
        ),
      ),
      MapAnimationOptions(duration: 600),
    );
  }

  CircleAnnotationOptions _placeMarker(
    MapPlaceMarker place, {
    required bool selected,
  }) {
    return CircleAnnotationOptions(
      geometry: _toMapboxPoint(place.point),
      circleRadius: selected ? 10 : 6,
      circleColor: (selected
              ? MapScreen.selectedPlaceMarkerColor
              : MapScreen.placeMarkerColor)
          .toARGB32(),
      circleStrokeColor: Colors.white.toARGB32(),
      circleStrokeWidth: selected ? 3 : 2,
      customData: {'placeId': place.id},
    );
  }

  void _retry() {
    _placeTaps?.cancel();
    _placeTaps = null;
    setState(() {
      _map = null;
      _lineManager = null;
      _placeManager = null;
      _markerManager = null;
      _styleLoaded = false;
      _loadFailed = false;
      _attempt++;
    });
  }

  PolylineAnnotationOptions _routeLine(List<GeoPoint> line) {
    return PolylineAnnotationOptions(
      geometry: LineString(
        coordinates: [
          // Mapbox uses (longitude, latitude) order.
          for (final point in line) Position(point.longitude, point.latitude),
        ],
      ),
      lineColor: MapScreen.routeLineColor.toARGB32(),
      lineWidth: 5,
      lineOpacity: 0.9,
    );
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

  Future<void> _fitCamera(MapboxMap map, RouteBounds bounds) async {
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
