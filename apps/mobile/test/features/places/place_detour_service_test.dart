import 'package:flutter_test/flutter_test.dart';
import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/places/place_models.dart';
import 'package:create_route/features/places/place_detour_service.dart';
import 'package:create_route/features/routing/route_models.dart';
import 'package:create_route/features/routing/route_service.dart';
import 'package:create_route/features/routing/waypoint_models.dart';
import 'package:create_route/features/recommendations/recommendation_detour_data.dart';

const origin = GeoPoint(39.9334, 32.8597);
const destination = GeoPoint(39.8468, 33.5153);

const baselineRoute = RouteResult(
  originCity: 'Ankara',
  destinationCity: 'Kırıkkale',
  origin: origin,
  destination: destination,
  distanceMeters: 80000,
  durationSeconds: 3600,
  geometryPoints: [origin, destination],
);

PlaceRecommendation createPlace(int index) {
  return PlaceRecommendation(
    id: 'place-$index',
    name: 'Place $index',
    latitude: 39.90,
    longitude: 33.10,
    category: 'historical',
    categories: const [],
    distanceFromRouteMeters: index * 100,
    distanceFromStartMeters: index * 1000,
    media: const PlaceMedia(),
  );
}

class RecordingRouteService extends RouteService {
  final List<String> requestedIds = [];
  final Set<String> failingIds = {};

  @override
  Future<RouteResult> calculateRouteByCoordinates({
    required String originCity,
    required String destinationCity,
    required GeoPoint origin,
    required GeoPoint destination,
    Waypoint? waypoint,
  }) async {
    final id = waypoint!.id;

    requestedIds.add(id);

    if (failingIds.contains(id)) {
      throw const RouteException(
        'Test routing failure',
        kind: RouteErrorKind.timeout,
      );
    }

    return RouteResult(
      originCity: originCity,
      destinationCity: destinationCity,
      origin: origin,
      destination: destination,
      distanceMeters: 85000,
      durationSeconds: 3900,
      geometryPoints: [origin, waypoint.coordinate, destination],
      waypoints: [waypoint],
    );
  }
}

void main() {
  late RecordingRouteService routeService;
  late PlaceDetourService service;

  setUp(() {
    routeService = RecordingRouteService();

    service = PlaceDetourService(
      routeService: routeService,
    );
  });

  tearDown(() {
    routeService.close();
  });

  test('Evaluates only 10 candidates from 79 places', () async {
    final places = List.generate(79, createPlace);

    final result = await service.evaluate(
      baselineRoute: baselineRoute,
      places: places.reversed.toList(),
    );

    expect(routeService.requestedIds.length, 10);
    expect(result.length, 10);

    expect(
      routeService.requestedIds,
      List.generate(10, (index) => 'place-$index'),
    );

    expect(places.length, 79);
  });

  test('Matches detour metrics with place IDs', () async {
    final result = await service.evaluate(
      baselineRoute: baselineRoute,
      places: [createPlace(1)],
    );

    final state = result['place-1'];

    expect(state?.status, RecommendationDetourStatus.ready);
    expect(state?.metrics?.extraDurationSeconds, 300);
    expect(state?.metrics?.extraDistanceMeters, 5000);
  });

  test('Supports custom candidate limits', () async {
    final result = await service.evaluate(
      baselineRoute: baselineRoute,
      places: List.generate(20, createPlace),
      maxCandidates: 3,
    );

    expect(routeService.requestedIds.length, 3);
    expect(result.length, 3);
  });

  test('Does not request routes for empty candidate lists', () async {
    final result = await service.evaluate(
      baselineRoute: baselineRoute,
      places: [],
    );

    expect(result, isEmpty);
    expect(routeService.requestedIds, isEmpty);
  });

  test('Preserves successful results when one candidate fails', () async {
    routeService.failingIds.add('place-1');

    final result = await service.evaluate(
      baselineRoute: baselineRoute,
      places: [
        createPlace(0),
        createPlace(1),
        createPlace(2),
      ],
    );

    expect(
      result['place-0']?.status,
      RecommendationDetourStatus.ready,
    );

    expect(
      result['place-1']?.status,
      RecommendationDetourStatus.error,
    );

    expect(
      result['place-2']?.status,
      RecommendationDetourStatus.ready,
    );

    expect(routeService.requestedIds.length, 3);
  });
  test('Stops remaining requests after cancellation', () async {
    final pending = service.evaluate(
      baselineRoute: baselineRoute,
      places: List.generate(79, createPlace),
    );

    service.cancel();

    final result = await pending;

    expect(routeService.requestedIds.length, 1);
    expect(result, isEmpty);

    routeService.requestedIds.clear();

    final restarted = await service.evaluate(
      baselineRoute: baselineRoute,
      places: List.generate(79, createPlace),
    );

    expect(routeService.requestedIds.length, 10);
    expect(restarted.length, 10);
  });
}
