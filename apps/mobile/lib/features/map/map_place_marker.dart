import 'dart:ui' show Color;

import 'geo_point.dart';

/// Kind of a place marker on [MapScreen] (SCRUM-119). Each kind is drawn
/// with its own fill colour and a short letter on top, the same way the
/// A/B markers are drawn (a circle plus a text layer).
enum PlaceMarkerCategory {
  historical(
      letter: 'H', color: Color(0xFF8D5524), labelPrefix: 'Tarihi mekân'),
  touristic(
    letter: 'T',
    color: Color(0xFF3F7CAC),
    labelPrefix: 'Turistik mekân',
  ),
  other(letter: '•', color: Color(0xFF78909C), labelPrefix: 'Mekân');

  const PlaceMarkerCategory({
    required this.letter,
    required this.color,
    required this.labelPrefix,
  });

  /// Short text drawn on the marker.
  final String letter;

  /// Fill colour of the (not selected) marker.
  final Color color;

  /// Turkish word shown before the place name in the map label.
  final String labelPrefix;
}

/// Maps a place category from the places API (for example `historical` or
/// `touristic`) to its marker kind. Case and surrounding spaces are
/// ignored; `historic` is accepted as historical; anything else, including
/// null or an empty string, is [PlaceMarkerCategory.other].
PlaceMarkerCategory placeMarkerCategoryFor(String? category) {
  switch (category?.trim().toLowerCase()) {
    case 'historical':
    case 'historic':
      return PlaceMarkerCategory.historical;
    case 'touristic':
      return PlaceMarkerCategory.touristic;
    default:
      return PlaceMarkerCategory.other;
  }
}

/// A place shown as a selectable marker on [MapScreen], for example a
/// tourist place recommendation. Kept separate from the places feature so
/// the map does not depend on it.
class MapPlaceMarker {
  const MapPlaceMarker({
    required this.id,
    required this.point,
    this.name = '',
    this.category = PlaceMarkerCategory.other,
  });

  /// Identifier passed back through `MapScreen.onPlaceTap`.
  final String id;

  final GeoPoint point;

  /// Place name, shown in the map label when the marker is tapped.
  final String name;

  /// Decides the marker's colour and letter (SCRUM-119).
  final PlaceMarkerCategory category;

  @override
  bool operator ==(Object other) =>
      other is MapPlaceMarker &&
      other.id == id &&
      other.point == point &&
      other.name == name &&
      other.category == category;

  @override
  int get hashCode => Object.hash(id, point, name, category);

  @override
  String toString() => 'MapPlaceMarker($id, $name, ${category.name}, $point)';
}
