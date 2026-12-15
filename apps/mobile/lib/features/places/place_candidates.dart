import 'place_models.dart';

const int defaultDetourCandidateLimit = 10;

List<PlaceRecommendation> selectDetourCandidates(
  List<PlaceRecommendation> places, {
  int maxCandidates = defaultDetourCandidateLimit,
}) {
  if (maxCandidates < 0) {
    throw ArgumentError.value(maxCandidates, 'maxCandidates');
  }

  final sorted = places.toList();

  sorted.sort((first, second) {
    final distanceComparison =
        first.distanceFromRouteMeters.compareTo(second.distanceFromRouteMeters);

    if (distanceComparison != 0) {
      return distanceComparison;
    }

    final startComparison =
        first.distanceFromStartMeters.compareTo(second.distanceFromStartMeters);

    if (startComparison != 0) {
      return startComparison;
    }

    return first.id.compareTo(second.id);
  });

  final seenIds = <String>{};

  return List<PlaceRecommendation>.unmodifiable(
    sorted.where((place) => seenIds.add(place.id)).take(maxCandidates),
  );
}
