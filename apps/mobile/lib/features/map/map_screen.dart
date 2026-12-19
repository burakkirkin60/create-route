import 'package:material_ui/material_ui.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../core/config/mapbox_config.dart';
import 'geo_point.dart';
import 'map_place_marker.dart';
import 'map_waypoint_marker.dart';
import 'place_tap_deduper.dart';
import 'route_camera.dart';
import 'route_end_markers.dart';
import 'route_endpoint_label.dart';
import 'route_line.dart';

/// Shows a Mapbox map. When both [origin] and [destination] are given, it
/// marks them as "A" and "B", draws [routeGeometry] between them and fits the
/// camera so the whole route is visible; otherwise it shows the whole of
/// Türkiye. Tapping A or B shows its city name near the top of the map.
///
/// An optional [waypoint] (a tourist place added to the route) is drawn as a
/// purple "1" marker between them; tapping it shows "Ara durak: <name>"
/// (SCRUM-118).
class MapScreen extends StatefulWidget {
  const MapScreen({
    super.key,
    this.origin,
    this.destination,
    this.originLabel,
    this.destinationLabel,
    this.routeGeometry = const [],
    this.waypoint,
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

  /// City name shown when the "A" (start) marker is tapped.
  final String? originLabel;

  /// City name shown when the "B" (destination) marker is tapped.
  final String? destinationLabel;

  /// Points of the calculated route line, drawn between [origin] and
  /// [destination] when at least two of them are valid coordinates; invalid
  /// points are skipped (see [validRoutePoints]).
  final List<GeoPoint> routeGeometry;

  /// Intermediate stop of the route, if one was added (SCRUM-118). Drawn
  /// above the route line and place markers but below the A/B markers, and
  /// included in the camera fit.
  final MapWaypointMarker? waypoint;

  /// Colour of the route line.
  static const Color routeLineColor = Color(0xFF234638);

  /// Tourist places shown as small markers along the route (SCRUM-72).
  final List<MapPlaceMarker> places;

  /// Id of the place to highlight; the camera moves to it when it changes.
  final String? selectedPlaceId;

  /// Called with the place id when the user taps a place marker.
  final ValueChanged<String>? onPlaceTap;

  /// Fill of a not selected touristic place (SCRUM-72). Since SCRUM-119
  /// each category has its own colour: see [PlaceMarkerCategory.color].
  static const Color placeMarkerColor = Color(0xFF3F7CAC);

  /// Fill of the selected place marker, whatever its category; it is also
  /// drawn larger and above the other place markers.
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
  State<MapScreen> createState() => MapScreenState();
}

/// State of [MapScreen]. Public only so widget tests can simulate a place
/// marker tap through [handlePlaceTap]; real taps need the native map.
class MapScreenState extends State<MapScreen> {
  // Created once and reused so rebuilds do not reset the camera.
  // Mapbox uses (longitude, latitude) order.
  static final _turkeyViewport = CameraViewportState(
    center: Point(coordinates: Position(35.0, 39.0)),
    zoom: 5,
  );

  MapboxMap? _map;
  PolylineAnnotationManager? _lineManager;
  CircleAnnotationManager? _placeManager;

  /// Category letters ("H", "T", "•") drawn over the place circles
  /// (SCRUM-119), directly above [_placeManager] and below the waypoint.
  PointAnnotationManager? _placeLetterManager;
  CircleAnnotationManager? _waypointManager;
  PointAnnotationManager? _waypointLetterManager;
  CircleAnnotationManager? _markerManager;
  PointAnnotationManager? _letterManager;
  Cancelable? _placeTaps;
  Cancelable? _placeLetterTaps;

  /// One physical tap can arrive through both the circle and the letter
  /// layer; only the first one is handled.
  final _placeTapDeduper = PlaceTapDeduper();

  /// The drawn place circles by place id, so a selection-only change can
  /// restyle two circles instead of redrawing every marker.
  final Map<String, CircleAnnotation> _placeCircles = {};

  /// Id of the place currently drawn as selected; may lag behind
  /// `widget.selectedPlaceId` until the queued update has run.
  String? _drawnSelectedId;

  /// Tap listeners of the A/B and waypoint markers and their letters.
  final List<Cancelable> _stopTaps = [];

  /// Gives access to the city label chip so marker taps can show it.
  final _endpointLabelKey = GlobalKey<RouteEndpointLabelState>();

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
        oldWidget.waypoint != widget.waypoint ||
        !identical(oldWidget.routeGeometry, widget.routeGeometry);
    final selectionChanged =
        oldWidget.selectedPlaceId != widget.selectedPlaceId;

    // SCRUM-120: a place label belongs to the selected marker. When the
    // selection moves away from it (cleared, or another place chosen from
    // the sheet), the label goes too.
    if (selectionChanged) {
      final label = _endpointLabelKey.currentState;
      final shownPlace = label?.shownPlace;
      if (shownPlace != null && shownPlace.id != widget.selectedPlaceId) {
        label?.hide();
      }
    }

    if (routeChanged) {
      // The label belongs to the old route's markers. A new or removed
      // waypoint also redraws the whole route, so its old marker is removed.
      _endpointLabelKey.currentState?.hide();
      _enqueue(_showRoute);
    } else if (selectionChanged ||
        !identical(oldWidget.places, widget.places)) {
      final placesChanged = !identical(oldWidget.places, widget.places);
      _enqueue(() async {
        final map = _map;
        if (map == null || !_styleLoaded) return;
        if (placesChanged) {
          await _redrawPlaces(map);
        } else {
          // Selection only: restyle the old and new selected circles.
          await _updatePlaceSelection(map);
        }
        if (selectionChanged) await _focusSelectedPlace(map);
      });
    }
  }

  @override
  void dispose() {
    _cancelTapListeners();
    _placeTapDeduper.dispose();
    super.dispose();
  }

  void _cancelTapListeners() {
    _placeTaps?.cancel();
    _placeTaps = null;
    _placeLetterTaps?.cancel();
    _placeLetterTaps = null;
    for (final taps in _stopTaps) {
      taps.cancel();
    }
    _stopTaps.clear();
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
          RouteEndpointLabel(
            key: _endpointLabelKey,
            originLabel: widget.originLabel,
            destinationLabel: widget.destinationLabel,
            waypointLabel: widget.waypoint?.name,
            topPadding: widget.topPadding,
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

  /// Draws the route line, the end points and the optional waypoint, and
  /// fits the camera to them. Called when the style loads and whenever the
  /// route or the waypoint changes.
  Future<void> _showRoute() async {
    final map = _map;
    if (map == null || !_styleLoaded) return;

    final origin = _origin;
    final destination = _destination;
    final waypoint = widget.waypoint;
    // Invalid points (NaN, out of range) are dropped so a broken route never
    // draws a broken line (SCRUM-116).
    final line = validRoutePoints(widget.routeGeometry);

    try {
      // Old lines, markers and letters are removed first, so a new route
      // replaces them instead of adding a second set.
      await _lineManager?.deleteAll();
      await _placeManager?.deleteAll();
      await _placeLetterManager?.deleteAll();
      _forgetDrawnPlaces();
      await _waypointManager?.deleteAll();
      await _waypointLetterManager?.deleteAll();
      await _markerManager?.deleteAll();
      await _letterManager?.deleteAll();
      if (origin == null || destination == null) return;

      // Managers are created in drawing order, each one drawn above the
      // previous: route line, place circles and their category letters,
      // waypoint circle and "1", then
      // the A/B circles and letters on top. All of them are created on the
      // first route, even when empty, so a later line or waypoint can never
      // cover the markers drawn above it.
      final lineManager = _lineManager ??=
          await map.annotations.createPolylineAnnotationManager();
      if (line.length >= 2) await lineManager.create(_routeLine(line));

      await _redrawPlaces(map);

      final waypointManager =
          _waypointManager ??= await _createStopCircleManager(map);
      final waypointLetterManager =
          _waypointLetterManager ??= await _createStopLetterManager(map);
      final markerManager =
          _markerManager ??= await _createStopCircleManager(map);
      final letterManager =
          _letterManager ??= await _createStopLetterManager(map);

      // A waypoint with invalid coordinates is skipped, not drawn.
      final waypointPoint = waypoint != null && isValidGeoPoint(waypoint.point)
          ? waypoint.point
          : null;
      if (waypointPoint != null) {
        await waypointManager.create(
          _marker(waypointPoint, RouteEndpoint.waypoint),
        );
        await waypointLetterManager.create(
          _letter(waypointPoint, RouteEndpoint.waypoint),
        );
      }

      // An end point with invalid coordinates is skipped, not drawn.
      final endpoints = <RouteEndpoint, GeoPoint>{
        if (isValidGeoPoint(origin)) RouteEndpoint.origin: origin,
        if (isValidGeoPoint(destination))
          RouteEndpoint.destination: destination,
      };
      if (endpoints.isNotEmpty) {
        await markerManager.createMulti([
          for (final entry in endpoints.entries)
            _marker(entry.value, entry.key),
        ]);
        await letterManager.createMulti([
          for (final entry in endpoints.entries)
            _letter(entry.value, entry.key),
        ]);
      }

      // With fewer than two valid line points the camera still fits the
      // end points and the waypoint.
      final cameraPoints = routeFitPoints(
        origin: origin,
        waypoint: waypointPoint,
        destination: destination,
        line: line,
      );
      if (cameraPoints.isNotEmpty) {
        await _fitCamera(map, routeBoundsForPoints(cameraPoints));
      }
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

  /// Draws the place markers: a circle in the category colour with its
  /// letter on top (SCRUM-119); the selected one larger, red and above the
  /// others. Each layer is created with a single batch call, so many places
  /// do not cost one platform round trip each.
  Future<void> _drawPlaces(MapboxMap map) async {
    // The line manager is created first in _showRoute; waiting for it keeps
    // the layer order line -> places -> waypoint -> A/B even if the places
    // arrive before the first route is drawn.
    if (_lineManager == null) return;
    final manager = _placeManager ??= await _createPlaceManager(map);
    final letterManager =
        _placeLetterManager ??= await _createPlaceLetterManager(map);

    // Options are built before anything is deleted, so the old markers are
    // only removed once the new ones are ready.
    final selectedId = widget.selectedPlaceId;
    final order = <MapPlaceMarker>[];
    MapPlaceMarker? selected;
    for (final place in widget.places) {
      if (place.id == selectedId) {
        selected = place;
      } else {
        order.add(place);
      }
    }
    // Added last so it is drawn above the other place markers.
    if (selected != null) order.add(selected);

    _forgetDrawnPlaces();
    await manager.deleteAll();
    await letterManager.deleteAll();
    if (order.isEmpty) return;

    final circles = await manager.createMulti([
      for (final place in order)
        _placeMarker(place, selected: place.id == selectedId),
    ]);
    await letterManager.createMulti([
      for (final place in order) _placeLetter(place),
    ]);

    // createMulti returns the annotations in the order of the options.
    if (circles.length == order.length) {
      for (var i = 0; i < order.length; i++) {
        final circle = circles[i];
        if (circle != null) _placeCircles[order[i].id] = circle;
      }
    }
    _drawnSelectedId = selected?.id;
  }

  /// [_drawPlaces], and if it fails, one more full redraw of both layers,
  /// so circles and letters are never left half drawn or out of sync.
  Future<void> _redrawPlaces(MapboxMap map) async {
    try {
      await _drawPlaces(map);
    } catch (error) {
      debugPrint('MapScreen: could not draw the places, retrying: $error');
      try {
        await _drawPlaces(map);
      } catch (error) {
        debugPrint('MapScreen: could not draw the places: $error');
      }
    }
  }

  /// Applies a selection-only change by restyling the previously selected
  /// circle and the newly selected one with `update`, without deleting and
  /// recreating the other markers. The letters look the same either way.
  /// Falls back to a full redraw if a circle is missing or an update fails.
  Future<void> _updatePlaceSelection(MapboxMap map) async {
    final manager = _placeManager;
    final target = widget.selectedPlaceId;
    final previous = _drawnSelectedId;
    if (target == previous) return;
    if (manager == null) return _redrawPlaces(map);

    try {
      for (final id in {previous, target}) {
        final place = findPlaceMarker(widget.places, id);
        // Not a drawn place (for example cleared or unknown): nothing to
        // restyle.
        if (place == null) continue;
        final circle = _placeCircles[place.id];
        if (circle == null) {
          throw StateError('no circle drawn for place ${place.id}');
        }
        final style = placeCircleStyle(place, selected: id == target);
        circle
          ..circleRadius = style.radius
          ..circleColor = style.color
          ..circleStrokeWidth = style.strokeWidth
          ..circleSortKey = style.sortKey;
        await manager.update(circle);
      }
      _drawnSelectedId = target;
    } catch (error) {
      debugPrint('MapScreen: could not update the selected place, '
          'redrawing: $error');
      await _redrawPlaces(map);
    }
  }

  void _forgetDrawnPlaces() {
    _placeCircles.clear();
    _drawnSelectedId = null;
  }

  Future<CircleAnnotationManager> _createPlaceManager(MapboxMap map) async {
    final manager = await map.annotations.createCircleAnnotationManager();
    _placeTaps?.cancel();
    _placeTaps = manager.tapEvents(
      onTap: (annotation) => handlePlaceAnnotationTap(annotation.customData),
    );
    return manager;
  }

  /// Creates the layer for the category letters. A tap on a letter counts
  /// as a tap on its place, since the letter covers most of the circle.
  Future<PointAnnotationManager> _createPlaceLetterManager(
    MapboxMap map,
  ) async {
    final manager = await map.annotations.createPointAnnotationManager();
    await manager.setTextFont(['Open Sans Bold', 'Arial Unicode MS Bold']);
    await manager.setTextAllowOverlap(true);
    await manager.setTextIgnorePlacement(true);
    _placeLetterTaps?.cancel();
    _placeLetterTaps = manager.tapEvents(
      onTap: (annotation) => handlePlaceAnnotationTap(annotation.customData),
    );
    return manager;
  }

  /// Called by the circle and letter layers' tap listeners.
  ///
  /// The same tap can come from both layers, so it is deduplicated. It is
  /// then handled on a later event-loop turn: changing the selection
  /// redraws the place layers, and mapbox_maps_flutter 2.31.1 fails (and
  /// leaves the circle layer empty) when a manager is changed while its own
  /// tap callback is still running.
  @visibleForTesting
  void handlePlaceAnnotationTap(Map<String, Object?>? data) {
    final placeId = data?['placeId'];
    if (placeId is! String || !_placeTapDeduper.accept(placeId)) return;
    Future<void>.delayed(Duration.zero, () {
      if (mounted) handlePlaceTap(placeId);
    });
  }

  /// Handles a tap on the place marker [placeId] (SCRUM-120): shows its
  /// name in the label chip and reports the tap through
  /// [MapScreen.onPlaceTap]. An unknown id or an empty name shows no label.
  /// If the tap clears the selection (tapping the selected marker again),
  /// [didUpdateWidget] hides the label once the new selection arrives.
  @visibleForTesting
  void handlePlaceTap(String placeId) {
    final place = findPlaceMarker(widget.places, placeId);
    final label = _endpointLabelKey.currentState;
    if (place == null) {
      label?.hide();
    } else {
      label?.showPlace(place);
    }
    widget.onPlaceTap?.call(placeId);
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
    final style = placeCircleStyle(place, selected: selected);
    return CircleAnnotationOptions(
      geometry: _toMapboxPoint(place.point),
      circleRadius: style.radius,
      circleColor: style.color,
      circleStrokeColor: Colors.white.toARGB32(),
      circleStrokeWidth: style.strokeWidth,
      circleSortKey: style.sortKey,
      customData: {'placeId': place.id},
    );
  }

  /// The category letter. It looks the same whether or not the place is
  /// selected, so a selection change only has to restyle circles.
  PointAnnotationOptions _placeLetter(MapPlaceMarker place) {
    return PointAnnotationOptions(
      geometry: _toMapboxPoint(place.point),
      textField: place.category.letter,
      textColor: Colors.white.toARGB32(),
      textSize: 11,
      textAnchor: TextAnchor.CENTER,
      customData: {'placeId': place.id},
    );
  }

  void _retry() {
    _cancelTapListeners();
    _endpointLabelKey.currentState?.hide();
    setState(() {
      _map = null;
      _lineManager = null;
      _placeManager = null;
      _placeLetterManager = null;
      _placeCircles.clear();
      _drawnSelectedId = null;
      _waypointManager = null;
      _waypointLetterManager = null;
      _markerManager = null;
      _letterManager = null;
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

  /// Creates a manager for the A/B or waypoint circles; a tap on one of them
  /// shows its label.
  Future<CircleAnnotationManager> _createStopCircleManager(
    MapboxMap map,
  ) async {
    final manager = await map.annotations.createCircleAnnotationManager();
    _stopTaps.add(
      manager.tapEvents(
        onTap: (annotation) => _onEndpointTap(annotation.customData),
      ),
    );
    return manager;
  }

  /// Creates a manager for the white "A"/"B" or "1" letters drawn over the
  /// circles.
  Future<PointAnnotationManager> _createStopLetterManager(
    MapboxMap map,
  ) async {
    final manager = await map.annotations.createPointAnnotationManager();
    // Bold font stack; Mapbox falls back to the next font if one is missing.
    await manager.setTextFont(['Open Sans Bold', 'Arial Unicode MS Bold']);
    // Always draw the letters, even where they overlap other map labels.
    await manager.setTextAllowOverlap(true);
    await manager.setTextIgnorePlacement(true);
    _stopTaps.add(
      manager.tapEvents(
        onTap: (annotation) => _onEndpointTap(annotation.customData),
      ),
    );
    return manager;
  }

  /// Shows the label when the A, B or waypoint marker (or its letter) is
  /// tapped.
  void _onEndpointTap(Map<String, Object>? data) {
    final endpoint = routeEndpointFromCustomData(data);
    if (endpoint != null) _endpointLabelKey.currentState?.show(endpoint);
  }

  CircleAnnotationOptions _marker(GeoPoint point, RouteEndpoint endpoint) {
    return CircleAnnotationOptions(
      geometry: _toMapboxPoint(point),
      // Large enough for the letter drawn on top.
      circleRadius: 11,
      circleColor: endpoint.color.toARGB32(),
      circleStrokeColor: Colors.white.toARGB32(),
      circleStrokeWidth: 3,
      customData: endpoint.customData,
    );
  }

  PointAnnotationOptions _letter(GeoPoint point, RouteEndpoint endpoint) {
    return PointAnnotationOptions(
      geometry: _toMapboxPoint(point),
      textField: endpoint.letter,
      textColor: Colors.white.toARGB32(),
      textSize: 13,
      textAnchor: TextAnchor.CENTER,
      customData: endpoint.customData,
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

/// The marker with [placeId] in [places], or `null` when there is none.
MapPlaceMarker? findPlaceMarker(List<MapPlaceMarker> places, String? placeId) {
  if (placeId == null) return null;
  for (final place in places) {
    if (place.id == placeId) return place;
  }
  return null;
}

/// Look of a place circle (SCRUM-119): the selected one is larger, red and
/// drawn above the others; the rest use their category colour. Shared by
/// the first draw and the in-place selection update so both look the same.
@visibleForTesting
({double radius, int color, double strokeWidth, double sortKey})
    placeCircleStyle(MapPlaceMarker place, {required bool selected}) {
  return (
    // Large enough for the category letter drawn on top.
    radius: selected ? 12 : 9,
    color:
        (selected ? MapScreen.selectedPlaceMarkerColor : place.category.color)
            .toARGB32(),
    strokeWidth: selected ? 3 : 2,
    sortKey: selected ? 1 : 0,
  );
}
