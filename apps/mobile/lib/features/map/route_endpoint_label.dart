import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'route_end_markers.dart';

/// A small chip near the top of the map that shows the city of a tapped A/B
/// marker, e.g. "Başlangıç: Ankara" (SCRUM-117), or the place name of the
/// tapped waypoint marker, e.g. "Ara durak: Aspendos" (SCRUM-118).
///
/// Shown near the top rather than as a SnackBar so the recommendation sheet
/// at the bottom of the screen cannot cover it. It hides itself after
/// [autoHideDuration], is replaced when the other marker is tapped and
/// disappears when tapped.
///
/// Must be a direct child of a [Stack]. [MapScreen] calls
/// [RouteEndpointLabelState.show] through a [GlobalKey] when a marker is
/// tapped; tests can call it the same way, since real map taps cannot run in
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
  RouteEndpoint? _shown;
  Timer? _hideTimer;

  /// The end point whose label is visible, or `null` when hidden.
  RouteEndpoint? get shownEndpoint => _shown;

  /// Shows the label of [endpoint], replacing any label already shown and
  /// restarting the auto-hide timer.
  void show(RouteEndpoint endpoint) {
    if (!mounted) return;
    _hideTimer?.cancel();
    _hideTimer = Timer(RouteEndpointLabel.autoHideDuration, hide);
    setState(() => _shown = endpoint);
  }

  /// Hides the label, if one is shown.
  void hide() {
    _hideTimer?.cancel();
    _hideTimer = null;
    if (!mounted || _shown == null) return;
    setState(() => _shown = null);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final endpoint = _shown;
    if (endpoint == null) return const SizedBox.shrink();

    final city = switch (endpoint) {
      RouteEndpoint.origin => widget.originLabel,
      RouteEndpoint.destination => widget.destinationLabel,
      RouteEndpoint.waypoint => widget.waypointLabel,
    };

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
              color: endpoint.color,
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
                        endpoint.letter,
                        style: TextStyle(
                          color: endpoint.color,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        routeEndpointLabel(endpoint, city),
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
