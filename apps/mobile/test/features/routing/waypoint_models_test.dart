import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/places/place_models.dart';
import 'package:create_route/features/routing/waypoint_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const antalya = GeoPoint(36.8969, 30.7133);
  const ankara = GeoPoint(39.9334, 32.8597);

  Waypoint buildPamukkale({int? visitDurationMinutes = 90}) {
    return Waypoint(
      id: 'place_pamukkale',
      name: 'Pamukkale Travertenleri',
      latitude: 37.9204,
      longitude: 29.1211,
      visitDurationMinutes: visitDurationMinutes,
    );
  }

  group('Waypoint validation and adaptation (SCRUM-44)', () {
    test('creates a valid waypoint and keeps visitDurationMinutes separate',
        () {
      final waypoint = buildPamukkale(visitDurationMinutes: 120);

      expect(waypoint.id, 'place_pamukkale');
      expect(waypoint.name, 'Pamukkale Travertenleri');
      expect(waypoint.coordinate, const GeoPoint(37.9204, 29.1211));
      expect(waypoint.visitDurationMinutes, 120);
      expect(waypoint.toApiJson(), <String, dynamic>{
        'id': 'place_pamukkale',
        'name': 'Pamukkale Travertenleri',
        'lat': 37.9204,
        'lng': 29.1211,
      });
    });

    test('adapts PlaceRecommendation from Dev4 into Waypoint', () {
      const place = PlaceRecommendation(
        id: 'osm_101',
        name: 'Kaputaş Plajı',
        latitude: 36.2289,
        longitude: 29.4489,
        category: 'touristic',
        categories: <String>['touristic', 'beach'],
        distanceFromRouteMeters: 1200,
        distanceFromStartMeters: 195000,
        media: PlaceMedia(),
      );

      final waypoint = Waypoint.fromPlaceRecommendation(
        place,
        visitDurationMinutes: 60,
      );

      expect(waypoint.id, 'osm_101');
      expect(waypoint.name, 'Kaputaş Plajı');
      expect(waypoint.latitude, 36.2289);
      expect(waypoint.longitude, 29.4489);
      expect(waypoint.visitDurationMinutes, 60);
    });

    test('rejects out-of-range, NaN, or empty fields', () {
      expect(
        () => Waypoint(
          id: '',
          name: 'Test',
          latitude: 38.0,
          longitude: 30.0,
        ),
        throwsA(isA<WaypointValidationException>()),
      );

      expect(
        () => Waypoint(
          id: 'p1',
          name: '   ',
          latitude: 38.0,
          longitude: 30.0,
        ),
        throwsA(isA<WaypointValidationException>()),
      );

      expect(
        () => Waypoint(
          id: 'p1',
          name: 'Invalid Lat',
          latitude: 91.0,
          longitude: 30.0,
        ),
        throwsA(isA<WaypointValidationException>()),
      );

      expect(
        () => Waypoint(
          id: 'p1',
          name: 'Invalid Lng',
          latitude: 38.0,
          longitude: -181.0,
        ),
        throwsA(isA<WaypointValidationException>()),
      );

      expect(
        () => Waypoint(
          id: 'p1',
          name: 'NaN Coord',
          latitude: double.nan,
          longitude: 30.0,
        ),
        throwsA(isA<WaypointValidationException>()),
      );

      expect(
        () => Waypoint(
          id: 'p1',
          name: 'Negative Visit',
          latitude: 38.0,
          longitude: 30.0,
          visitDurationMinutes: -10,
        ),
        throwsA(isA<WaypointValidationException>()),
      );
    });
  });

  group('RouteWaypointPlan ordering and constraints (SCRUM-44)', () {
    test('maintains A -> Waypoint -> B coordinate sequence', () {
      final pamukkale = buildPamukkale();
      final plan = RouteWaypointPlan(
        originCity: 'Antalya',
        destinationCity: 'Ankara',
        origin: antalya,
        destination: ankara,
      ).addWaypoint(pamukkale);

      expect(plan.hasWaypoint, isTrue);
      expect(plan.activeWaypoint, pamukkale);
      expect(plan.orderedCoordinates, <GeoPoint>[
        antalya,
        pamukkale.coordinate,
        ankara,
      ]);

      final apiJson = plan.toCalculateRequestJson();
      expect(apiJson['origin'], <String, double>{
        'lat': antalya.latitude,
        'lng': antalya.longitude,
      });
      expect(apiJson['destination'], <String, double>{
        'lat': ankara.latitude,
        'lng': ankara.longitude,
      });
      expect((apiJson['waypoints'] as List).length, 1);
    });

    test('prevents duplicate waypoint addition', () {
      final pamukkale = buildPamukkale();
      final plan = RouteWaypointPlan(
        originCity: 'Antalya',
        destinationCity: 'Ankara',
        origin: antalya,
        destination: ankara,
        waypoints: <Waypoint>[pamukkale],
      );

      expect(
        () => plan.addWaypoint(pamukkale),
        throwsA(isA<WaypointValidationException>()),
      );
    });

    test('enforces single waypoint limit in v1 and allows replace/clear', () {
      final pamukkale = buildPamukkale();
      final kaputas = Waypoint(
        id: 'place_kaputas',
        name: 'Kaputaş Plajı',
        latitude: 36.2289,
        longitude: 29.4489,
      );

      final planWithOne = RouteWaypointPlan(
        originCity: 'Antalya',
        destinationCity: 'Ankara',
        origin: antalya,
        destination: ankara,
        waypoints: <Waypoint>[pamukkale],
      );

      expect(
        () => planWithOne.addWaypoint(kaputas),
        throwsA(isA<WaypointValidationException>()),
      );

      final replaced = planWithOne.replaceWaypoint(kaputas);
      expect(replaced.activeWaypoint, kaputas);
      expect(replaced.orderedCoordinates, <GeoPoint>[
        antalya,
        kaputas.coordinate,
        ankara,
      ]);

      final cleared = replaced.clearWaypoints();
      expect(cleared.hasWaypoint, isFalse);
      expect(cleared.orderedCoordinates, <GeoPoint>[antalya, ankara]);
    });

    test('rejects waypoint with identical coordinates to origin or destination',
        () {
      final sameAsOrigin = Waypoint(
        id: 'same_origin',
        name: 'Antalya Merkez',
        latitude: antalya.latitude,
        longitude: antalya.longitude,
      );

      expect(
        () => RouteWaypointPlan(
          originCity: 'Antalya',
          destinationCity: 'Ankara',
          origin: antalya,
          destination: ankara,
          waypoints: <Waypoint>[sameAsOrigin],
        ),
        throwsA(isA<WaypointValidationException>()),
      );
    });
  });
}
