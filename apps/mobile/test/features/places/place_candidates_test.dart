import 'package:flutter_test/flutter_test.dart';
import 'package:create_route/features/places/place_models.dart';
import 'package:create_route/features/places/place_candidates.dart';

PlaceRecommendation createPlace(
  String id,
  int distance, {
  int distanceFromStart = 0,
}) {
  return PlaceRecommendation(
    id: id,
    name: 'Place $id',
    latitude: 39.9334,
    longitude: 32.8597,
    category: 'historical',
    categories: const [],
    distanceFromRouteMeters: distance,
    distanceFromStartMeters: distanceFromStart,
    media: const PlaceMedia(),
  );
}

void main() {
  test('Limits candidates to 10 by default', () {
    final places = List.generate(
      79,
      (index) => createPlace('$index', index * 100),
    );

    final result = selectDetourCandidates(places);

    expect(result.length, 10);
  });

  test('Selects places closest to the route', () {
    final places = [
      createPlace('A', 500),
      createPlace('B', 100),
      createPlace('C', 300),
    ];

    final result = selectDetourCandidates(places);

    expect(result.map((place) => place.id), ['B', 'C', 'A']);
  });

  test('Supports a custom candidate limit', () {
    final places = [
      createPlace('A', 100),
      createPlace('B', 200),
      createPlace('C', 300),
    ];

    final result = selectDetourCandidates(
      places,
      maxCandidates: 2,
    );

    expect(result.length, 2);
  });

  test('Removes duplicate candidate IDs', () {
    final places = [
      createPlace('A', 100),
      createPlace('A', 200),
      createPlace('B', 300),
    ];

    final result = selectDetourCandidates(places);

    expect(result.map((place) => place.id), ['A', 'B']);
  });

  test('Handles an empty place list', () {
    expect(selectDetourCandidates([]), isEmpty);
  });

  test('Preserves the original place list', () {
    final places = [
      createPlace('A', 500),
      createPlace('B', 100),
    ];

    selectDetourCandidates(places);

    expect(places.map((place) => place.id), ['A', 'B']);
  });

  test('Rejects negative candidate limits', () {
    expect(
      () => selectDetourCandidates([], maxCandidates: -1),
      throwsArgumentError,
    );
  });

  test('Handles a zero candidate limit', () {
    final places = [createPlace('A', 100)];

    expect(
      selectDetourCandidates(places, maxCandidates: 0),
      isEmpty,
    );
  });

  test('Uses distance from route start when distances are equal', () {
    final places = [
      createPlace('A', 100, distanceFromStart: 5000),
      createPlace('B', 100, distanceFromStart: 1000),
    ];

    final result = selectDetourCandidates(places);

    expect(result.map((place) => place.id), ['B', 'A']);
  });

  test('Uses place ID when both distances are equal', () {
    final places = [
      createPlace('B', 100),
      createPlace('A', 100),
    ];

    final result = selectDetourCandidates(places);

    expect(result.map((place) => place.id), ['A', 'B']);
  });

  test('Returns all candidates when below the limit', () {
    final places = [
      createPlace('A', 100),
      createPlace('B', 200),
    ];

    expect(selectDetourCandidates(places).length, 2);
  });

  test('Returns an unmodifiable candidate list', () {
    final result = selectDetourCandidates([
      createPlace('A', 100),
    ]);

    expect(
      () => result.add(createPlace('B', 200)),
      throwsUnsupportedError,
    );
  });
}
