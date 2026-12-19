import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/map/map_place_marker.dart';
import 'package:create_route/features/map/map_screen.dart';
import 'package:create_route/features/map/route_end_markers.dart';
import 'package:create_route/features/map/route_endpoint_label.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('placeMarkerCategoryFor (SCRUM-119)', () {
    test('maps the API categories', () {
      expect(
        placeMarkerCategoryFor('historical'),
        PlaceMarkerCategory.historical,
      );
      expect(
        placeMarkerCategoryFor('touristic'),
        PlaceMarkerCategory.touristic,
      );
    });

    test('ignores case and surrounding spaces, accepts "historic"', () {
      expect(
        placeMarkerCategoryFor('  Historical '),
        PlaceMarkerCategory.historical,
      );
      expect(
          placeMarkerCategoryFor('HISTORIC'), PlaceMarkerCategory.historical);
      expect(
        placeMarkerCategoryFor('Touristic'),
        PlaceMarkerCategory.touristic,
      );
    });

    test('anything else is "other"', () {
      expect(placeMarkerCategoryFor(null), PlaceMarkerCategory.other);
      expect(placeMarkerCategoryFor(''), PlaceMarkerCategory.other);
      expect(placeMarkerCategoryFor('museum'), PlaceMarkerCategory.other);
      expect(placeMarkerCategoryFor('photograph'), PlaceMarkerCategory.other);
    });
  });

  group('PlaceMarkerCategory', () {
    test('uses the letters H, T and •', () {
      expect(PlaceMarkerCategory.historical.letter, 'H');
      expect(PlaceMarkerCategory.touristic.letter, 'T');
      expect(PlaceMarkerCategory.other.letter, '•');
    });

    test('has Turkish label prefixes', () {
      expect(PlaceMarkerCategory.historical.labelPrefix, 'Tarihi mekân');
      expect(PlaceMarkerCategory.touristic.labelPrefix, 'Turistik mekân');
      expect(PlaceMarkerCategory.other.labelPrefix, 'Mekân');
    });

    test('colours differ from each other, the selection and the stops', () {
      final colours = {
        for (final category in PlaceMarkerCategory.values) category.color,
      };
      expect(colours, hasLength(PlaceMarkerCategory.values.length));
      expect(colours, isNot(contains(MapScreen.selectedPlaceMarkerColor)));
      for (final stop in RouteEndpoint.values) {
        expect(colours, isNot(contains(stop.color)));
      }
    });
  });

  group('MapPlaceMarker', () {
    test('defaults to an unnamed "other" place', () {
      const marker = MapPlaceMarker(id: 'p1', point: GeoPoint(37, 31));
      expect(marker.name, isEmpty);
      expect(marker.category, PlaceMarkerCategory.other);
    });

    test('has value equality', () {
      const a = MapPlaceMarker(
        id: 'p1',
        point: GeoPoint(37, 31),
        name: 'Aspendos',
        category: PlaceMarkerCategory.historical,
      );
      const b = MapPlaceMarker(
        id: 'p1',
        point: GeoPoint(37, 31),
        name: 'Aspendos',
        category: PlaceMarkerCategory.historical,
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(
        a,
        isNot(
          const MapPlaceMarker(
            id: 'p1',
            point: GeoPoint(37, 31),
            name: 'Aspendos',
            category: PlaceMarkerCategory.touristic,
          ),
        ),
      );
    });
  });

  group('place label helpers (SCRUM-120)', () {
    const places = [
      MapPlaceMarker(
        id: 'p1',
        point: GeoPoint(37, 31),
        name: ' Aspendos ',
        category: PlaceMarkerCategory.historical,
      ),
      MapPlaceMarker(id: 'p2', point: GeoPoint(36, 30), name: 'Çarşı'),
    ];

    test('findPlaceMarker finds by id and returns null otherwise', () {
      expect(findPlaceMarker(places, 'p2'), places.last);
      expect(findPlaceMarker(places, 'missing'), isNull);
      expect(findPlaceMarker(places, null), isNull);
      expect(findPlaceMarker(const [], 'p1'), isNull);
    });

    test('placeMarkerLabel adds the Turkish prefix and trims the name', () {
      expect(placeMarkerLabel(places.first), 'Tarihi mekân: Aspendos');
      expect(placeMarkerLabel(places.last), 'Mekân: Çarşı');
    });
  });

  group('placeCircleStyle', () {
    const place = MapPlaceMarker(
      id: 'p1',
      point: GeoPoint(37, 31),
      category: PlaceMarkerCategory.historical,
    );

    test('uses the category colour when not selected', () {
      final style = placeCircleStyle(place, selected: false);
      expect(style.color, PlaceMarkerCategory.historical.color.toARGB32());
      expect(style.sortKey, 0);
    });

    test('selected is larger, red and drawn on top', () {
      final normal = placeCircleStyle(place, selected: false);
      final selected = placeCircleStyle(place, selected: true);
      expect(selected.color, MapScreen.selectedPlaceMarkerColor.toARGB32());
      expect(selected.radius, greaterThan(normal.radius));
      expect(selected.strokeWidth, greaterThan(normal.strokeWidth));
      expect(selected.sortKey, greaterThan(normal.sortKey));
    });
  });

  group('placeFocusZoomFor (SCRUM-120)', () {
    test('zooms in close enough to tell city places apart', () {
      expect(MapScreen.placeFocusZoom, greaterThanOrEqualTo(13));
      expect(placeFocusZoomFor(5), MapScreen.placeFocusZoom);
      expect(placeFocusZoomFor(9), MapScreen.placeFocusZoom);
    });

    test('never zooms out when the map is already closer', () {
      expect(placeFocusZoomFor(MapScreen.placeFocusZoom),
          MapScreen.placeFocusZoom);
      expect(placeFocusZoomFor(15.5), 15.5);
    });
  });
}
