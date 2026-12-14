import 'dart:ui' show Color;

import 'package:create_route/features/map/route_end_markers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('start is "A" in orange, destination is "B" in dark green', () {
    expect(RouteEndpoint.origin.letter, 'A');
    expect(RouteEndpoint.destination.letter, 'B');
    expect(RouteEndpoint.origin.color, const Color(0xFFE7A76C));
    expect(RouteEndpoint.destination.color, const Color(0xFF234638));
  });

  test('waypoint is "1" in purple, unlike A, B and the place markers', () {
    expect(RouteEndpoint.waypoint.letter, '1');
    expect(RouteEndpoint.waypoint.color, const Color(0xFF7E57C2));
    final otherColors = {
      RouteEndpoint.origin.color,
      RouteEndpoint.destination.color,
      const Color(0xFF3F7CAC), // MapScreen.placeMarkerColor
      const Color(0xFFD9534F), // MapScreen.selectedPlaceMarkerColor
    };
    expect(otherColors, isNot(contains(RouteEndpoint.waypoint.color)));
  });

  group('routeEndpointLabel', () {
    test('adds the city name after the prefix', () {
      expect(
        routeEndpointLabel(RouteEndpoint.origin, 'Ankara'),
        'Başlangıç: Ankara',
      );
      expect(
        routeEndpointLabel(RouteEndpoint.destination, 'Antalya'),
        'Varış: Antalya',
      );
    });

    test('labels the waypoint with its place name', () {
      expect(
        routeEndpointLabel(RouteEndpoint.waypoint, ' Aspendos '),
        'Ara durak: Aspendos',
      );
      expect(routeEndpointLabel(RouteEndpoint.waypoint, null), 'Ara durak');
    });

    test('shows only the prefix without a city name', () {
      expect(routeEndpointLabel(RouteEndpoint.origin, null), 'Başlangıç');
      expect(routeEndpointLabel(RouteEndpoint.destination, '  '), 'Varış');
    });

    test('trims spaces around the city name', () {
      expect(
        routeEndpointLabel(RouteEndpoint.origin, ' İstanbul '),
        'Başlangıç: İstanbul',
      );
    });
  });

  group('routeEndpointFromCustomData', () {
    test('maps each marker\'s data back to its end point', () {
      for (final endpoint in RouteEndpoint.values) {
        expect(routeEndpointFromCustomData(endpoint.customData), endpoint);
      }
    });

    test('returns null for place markers and missing data', () {
      expect(routeEndpointFromCustomData({'placeId': 'p1'}), isNull);
      expect(routeEndpointFromCustomData(null), isNull);
      expect(routeEndpointFromCustomData(const {}), isNull);
      expect(
        routeEndpointFromCustomData({RouteEndpoint.customDataKey: 'other'}),
        isNull,
      );
    });
  });
}
