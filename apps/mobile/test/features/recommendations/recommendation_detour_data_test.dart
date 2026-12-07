import 'package:flutter_test/flutter_test.dart';

import '../../../lib/features/places/place_models.dart';
import '../../../lib/features/recommendations/recommendation_detour_data.dart';

PlaceRecommendation createPlace(String id) {
  return PlaceRecommendation(
    id: id,
    name: 'Place $id',
    latitude: 0,
    longitude: 0,
    category: 'historical',
    categories: const ['historical'],
    distanceFromRouteMeters: 0,
    distanceFromStartMeters: 0,
    media: const PlaceMedia(),
  );
}

RecommendationDetourState ready(int extraSeconds) {
  return RecommendationDetourState.ready(
    RecommendationDetourMetrics(
      totalTravelDurationSeconds: 24000,
      extraDurationSeconds: extraSeconds,
      extraDistanceMeters: 12000,
    ),
  );
}

void main() {
  test('formats total travel duration', () {
    expect(formatTravelDuration(0), '0 dk');
    expect(formatTravelDuration(1500), '25 dk');
    expect(formatTravelDuration(3900), '1 sa 5 dk');
    expect(formatTravelDuration(24120), '6 sa 42 dk');
  });

  test('rejects negative total duration', () {
    expect(
      () => formatTravelDuration(-60),
      throwsArgumentError,
    );
  });

  test('formats additional duration', () {
    expect(formatExtraDuration(0), '0 dk');
    expect(formatExtraDuration(1500), '+25 dk');
    expect(formatExtraDuration(3900), '+1 sa 5 dk');
    expect(formatExtraDuration(-600), '-10 dk');
  });

  test('formats additional distance', () {
    expect(formatExtraDistance(0), '0 km');
    expect(formatExtraDistance(500), '+500 m');
    expect(formatExtraDistance(18000), '+18.0 km');
    expect(formatExtraDistance(-1500), '-1.5 km');
  });

  test('keeps driving duration and visit duration separate', () {
    const metrics = RecommendationDetourMetrics(
      totalTravelDurationSeconds: 24120,
      extraDurationSeconds: 1500,
      extraDistanceMeters: 18000,
      visitDurationSeconds: 2700,
    );

    final state = RecommendationDetourState.ready(metrics);

    expect(state.status, RecommendationDetourStatus.ready);
    expect(metrics.formattedTotalDuration, '6 sa 42 dk');
    expect(metrics.formattedExtraDuration, '+25 dk');
    expect(metrics.formattedVisitDuration, '45 dk');
  });

  test('invalid metrics produce error state', () {
    const invalidMetrics = [
      RecommendationDetourMetrics(
        totalTravelDurationSeconds: -60,
        extraDurationSeconds: 0,
        extraDistanceMeters: 0,
      ),
      RecommendationDetourMetrics(
        totalTravelDurationSeconds: 60,
        extraDurationSeconds: 120,
        extraDistanceMeters: 0,
      ),
      RecommendationDetourMetrics(
        totalTravelDurationSeconds: 24000,
        extraDurationSeconds: 600,
        extraDistanceMeters: 1000,
        visitDurationSeconds: -60,
      ),
    ];

    for (final metrics in invalidMetrics) {
      final state = RecommendationDetourState.ready(metrics);

      expect(
        state.status,
        RecommendationDetourStatus.error,
      );

      expect(state.metrics, isNull);
    }
  });

  test('sorts calculated places by extra duration', () {
    final places = [
      createPlace('1'),
      createPlace('2'),
      createPlace('3'),
      createPlace('4'),
      createPlace('5'),
      createPlace('6'),
      createPlace('7'),
    ];

    final states = {
      '1': ready(1500),
      '2': ready(300),
      '3': const RecommendationDetourState.loading(),
      '4': ready(0),
      '5': const RecommendationDetourState.error(),
      '6': const RecommendationDetourState.pending(),
    };

    final sorted = sortRecommendationsByDetour(
      places,
      states,
    );

    expect(
      sorted.map((place) => place.id).toList(),
      ['4', '2', '1', '3', '5', '6', '7'],
    );
  });

  test('preserves equal values and original list order', () {
    final places = [
      createPlace('1'),
      createPlace('2'),
      createPlace('3'),
    ];

    final states = {
      '1': ready(1200),
      '2': ready(600),
      '3': ready(600),
    };

    final sorted = sortRecommendationsByDetour(
      places,
      states,
    );

    expect(
      sorted.map((place) => place.id).toList(),
      ['2', '3', '1'],
    );

    expect(
      places.map((place) => place.id).toList(),
      ['1', '2', '3'],
    );
  });

  test('sorts using actual seconds instead of rounded minutes', () {
    final places = [
      createPlace('1'),
      createPlace('2'),
    ];

    final states = {
      '1': ready(620),
      '2': ready(600),
    };

    final sorted = sortRecommendationsByDetour(
      places,
      states,
    );

    expect(
      sorted.map((place) => place.id).toList(),
      ['2', '1'],
    );
  });
}
