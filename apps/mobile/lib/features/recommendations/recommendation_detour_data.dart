import '../places/place_models.dart';

/// Calculation states for tourist route recommendations.
enum RecommendationDetourStatus {
  pending,
  loading,
  ready,
  error,
}

/// Route metrics supplied by the routing layer.
///
/// All durations are in seconds.
/// Additional distance is in meters.
/// Additional values are signed differences.
/// Visit duration is separate from driving duration.
class RecommendationDetourMetrics {
  const RecommendationDetourMetrics({
    required this.totalTravelDurationSeconds,
    required this.extraDurationSeconds,
    required this.extraDistanceMeters,
    this.visitDurationSeconds,
  });

  final int totalTravelDurationSeconds;
  final int extraDurationSeconds;
  final int extraDistanceMeters;
  final int? visitDurationSeconds;

  bool get isValid =>
      totalTravelDurationSeconds >= 0 &&
      extraDurationSeconds <= totalTravelDurationSeconds &&
      (visitDurationSeconds == null || visitDurationSeconds! >= 0);

  String get formattedTotalDuration =>
      formatTravelDuration(totalTravelDurationSeconds);

  String get formattedExtraDuration =>
      formatExtraDuration(extraDurationSeconds);

  String get formattedExtraDistance => formatExtraDistance(extraDistanceMeters);

  String? get formattedVisitDuration => visitDurationSeconds == null
      ? null
      : formatTravelDuration(visitDurationSeconds!);
}

/// UI state for the detour calculation of a single place.
class RecommendationDetourState {
  const RecommendationDetourState._(
    this.status, [
    this.metrics,
  ]);

  const RecommendationDetourState.pending()
      : this._(RecommendationDetourStatus.pending);

  const RecommendationDetourState.loading()
      : this._(RecommendationDetourStatus.loading);

  const RecommendationDetourState.error()
      : this._(RecommendationDetourStatus.error);

  factory RecommendationDetourState.ready(
    RecommendationDetourMetrics metrics,
  ) {
    if (!metrics.isValid) {
      return const RecommendationDetourState.error();
    }

    return RecommendationDetourState._(
      RecommendationDetourStatus.ready,
      metrics,
    );
  }

  final RecommendationDetourStatus status;
  final RecommendationDetourMetrics? metrics;
}

/// Formats driving or visit duration as hours and minutes.
String formatTravelDuration(int seconds) {
  if (seconds < 0) {
    throw ArgumentError.value(seconds, 'seconds');
  }

  final totalMinutes = (seconds / 60).round();
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;

  if (hours == 0) {
    return '$minutes dk';
  }

  return '$hours sa $minutes dk';
}

/// Formats additional driving duration.
String formatExtraDuration(int seconds) {
  final roundedMinutes = (seconds.abs() / 60).round();

  if (roundedMinutes == 0) {
    return '0 dk';
  }

  final sign = seconds < 0 ? '-' : '+';

  return '$sign${formatTravelDuration(seconds.abs())}';
}

/// Formats additional route distance.
String formatExtraDistance(int meters) {
  if (meters == 0) {
    return '0 km';
  }

  final sign = meters < 0 ? '-' : '+';
  final absoluteMeters = meters.abs();

  if (absoluteMeters < 1000) {
    return '$sign$absoluteMeters m';
  }

  final kilometers = absoluteMeters / 1000;

  return '$sign${kilometers.toStringAsFixed(1)} km';
}

/// Sorts calculated recommendations by additional driving duration.
///
/// Pending, loading and failed calculations appear last.
/// Equal values preserve their original order.
/// The original list is not modified.
List<PlaceRecommendation> sortRecommendationsByDetour(
  List<PlaceRecommendation> places,
  Map<String, RecommendationDetourState> states,
) {
  final indexedPlaces = places.asMap().entries.toList();

  indexedPlaces.sort((first, second) {
    final firstDuration = states[first.value.id]?.metrics?.extraDurationSeconds;

    final secondDuration =
        states[second.value.id]?.metrics?.extraDurationSeconds;

    if (firstDuration == null && secondDuration == null) {
      return first.key.compareTo(second.key);
    }

    if (firstDuration == null) {
      return 1;
    }

    if (secondDuration == null) {
      return -1;
    }

    final comparison = firstDuration.compareTo(secondDuration);

    return comparison == 0 ? first.key.compareTo(second.key) : comparison;
  });

  return indexedPlaces.map((entry) => entry.value).toList(growable: false);
}
