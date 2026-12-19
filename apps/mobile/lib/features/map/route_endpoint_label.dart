import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'map_place_marker.dart';
import 'route_end_markers.dart';

/// A small chip near the top of the map that shows the city of a tapped A/B
/// marker, e.g. "Başlangıç: Ankara" (SCRUM-117), or the place name of the
/// tapped waypoint marker, e.g. "Ara durak: Aspendos" (SCRUM-118), or the
/// name of a tapped place marker with its category, e.g.
/// "Tarihi mekân: Aspendos" (SCRUM-120).
///
/// Shown near the top rather than as a SnackBar so the recommendation sheet
/// at the bottom of the screen cannot cover it. It hides itself after
/// [autoHideDuration], is replaced when the other marker is tapped and
/// disappears when tapped.
///
/// Must be a direct child of a [Stack]. [MapScreen] calls
/// [RouteEndpointLabelState.show] or [RouteEndpointLabelState.showPlace]
/// through a [GlobalKey] when a marker is tapped; tests can call it the same way, since real map taps cannot run in
/// widget tests.
class RouteEndpointLabel extends StatefulWidget {
  const RouteEndpointLabel({
    super.key,
    this.originLabel,
    this.destinationLabel,
    this.waypointLabel,
    required this.topPadding,
  });

  /// City name of the start point, if known.
  final String? originLabel;

  /// City name of the destination, if known.
  final String? destinationLabel;

  /// Place name of the intermediate stop, if any.
  final String? waypointLabel;

  /// Distance from the top of the map; matches `MapScreen.topPadding` so the
  /// chip sits just below the area kept free for the info bar.
  final double topPadding;

  /// How long the chip stays visible after a tap.
  static const autoHideDuration = Duration(seconds: 3);

  static const chipKey = Key('route_endpoint_label');

  @override
  State<RouteEndpointLabel> createState() => RouteEndpointLabelState();
}

class RouteEndpointLabelState extends State<RouteEndpointLabel> {
  // At most one of these is set: the chip shows either a route stop or a
  // place marker.
  RouteEndpoint? _shown;
  MapPlaceMarker? _shownPlace;
  Timer? _hideTimer;

  /// The end point whose label is visible, or `null` when hidden or when a
  /// place label is shown.
  RouteEndpoint? get shownEndpoint => _shown;

  /// The place whose label is visible, or `null` (SCRUM-120).
  MapPlaceMarker? get shownPlace => _shownPlace;

  /// Shows the label of [endpoint], replacing any label already shown and
  /// restarting the auto-hide timer.
  void show(RouteEndpoint endpoint) {
    if (!mounted) return;
    _restartHideTimer();
    setState(() {
      _shown = endpoint;
      _shownPlace = null;
    });
  }

  /// Shows "<category prefix>: <name>" for a tapped place marker
  /// (SCRUM-120), with the same style, replacement and auto-hide as the A/B
  /// labels. A place without a name shows nothing: any label already shown
  /// is hidden, so it never describes a different marker.
  void showPlace(MapPlaceMarker place) {
    if (!mounted) return;
    if (place.name.trim().isEmpty) {
      hide();
      return;
    }
    _restartHideTimer();
    setState(() {
      _shown = null;
      _shownPlace = place;
    });
  }

  /// Hides the label, if one is shown.
  void hide() {
    _hideTimer?.cancel();
    _hideTimer = null;
    if (!mounted || (_shown == null && _shownPlace == null)) return;
    setState(() {
      _shown = null;
      _shownPlace = null;
    });
  }

  void _restartHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(RouteEndpointLabel.autoHideDuration, hide);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final endpoint = _shown;
    final place = _shownPlace;
    final Color color;
    final String letter;
    final String text;
    if (endpoint != null) {
      final city = switch (endpoint) {
        RouteEndpoint.origin => widget.originLabel,
        RouteEndpoint.destination => widget.destinationLabel,
        RouteEndpoint.waypoint => widget.waypointLabel,
      };
      color = endpoint.color;
      letter = endpoint.letter;
      text = routeEndpointLabel(endpoint, city);
    } else if (place != null) {
      color = place.category.color;
      letter = place.category.letter;
      text = placeMarkerLabel(place);
    } else {
      return const SizedBox.shrink();
    }

    return Positioned(
      top: widget.topPadding,
      left: 16,
      right: 16,
      child: Center(
        child: Semantics(
          liveRegion: true,
          button: true,
          hint: 'Kapatmak için dokun',
          child: GestureDetector(
            key: RouteEndpointLabel.chipKey,
            onTap: hide,
            child: Material(
              color: color,
              elevation: 3,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 11,
                      backgroundColor: Colors.white,
                      child: Text(
                        letter,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        text,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Text shown when a place marker is tapped (SCRUM-120), for example
/// "Tarihi mekân: Aspendos" or "Mekân: Çarşı".
String placeMarkerLabel(MapPlaceMarker place) =>
    '${place.category.labelPrefix}: ${place.name.trim()}';
