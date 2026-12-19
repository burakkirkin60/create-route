import 'dart:ui' show Color;

/// The labelled stops of a route: the two end points, shown on the map as
/// "A" (start) and "B" (destination) markers (SCRUM-117), and the optional
/// intermediate stop, shown as a purple "1" marker (SCRUM-118).
enum RouteEndpoint {
  origin(letter: 'A', color: Color(0xFFE7A76C), labelPrefix: 'Başlangıç'),
  destination(letter: 'B', color: Color(0xFF234638), labelPrefix: 'Varış'),

  /// The tourist place added between A and B. v1 allows one, hence "1".
  waypoint(letter: '1', color: Color(0xFF7E57C2), labelPrefix: 'Ara durak');

  const RouteEndpoint({
    required this.letter,
    required this.color,
    required this.labelPrefix,
  });

  /// Letter drawn on the marker.
  final String letter;

  /// Fill colour of the marker.
  final Color color;

  /// Word shown before the city name when the marker is tapped.
  final String labelPrefix;

  /// Key under which a map annotation stores which end point it belongs to.
  static const customDataKey = 'routeEndpoint';

  /// Data attached to the marker annotations so a tap can be mapped back to
  /// this end point with [routeEndpointFromCustomData].
  Map<String, Object> get customData => {customDataKey: name};
}

/// Text shown when [endpoint]'s marker is tapped, for example
/// "Başlangıç: Ankara" or "Ara durak: Aspendos". [city] is the city name for
/// A/B and the place name for the waypoint. Without a name only the prefix
/// is shown.
String routeEndpointLabel(RouteEndpoint endpoint, String? city) {
  final name = city?.trim() ?? '';
  return name.isEmpty ? endpoint.labelPrefix : '${endpoint.labelPrefix}: $name';
}

/// Returns the end point stored in a tapped annotation's [data], or `null`
/// if the annotation is not an A/B or waypoint marker (for example a place
/// marker).
RouteEndpoint? routeEndpointFromCustomData(Map<String, Object?>? data) {
  final value = data?[RouteEndpoint.customDataKey];
  for (final endpoint in RouteEndpoint.values) {
    if (endpoint.name == value) return endpoint;
  }
  return null;
}
