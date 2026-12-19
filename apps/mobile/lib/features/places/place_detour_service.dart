import '../recommendations/recommendation_detour_data.dart';
import '../routing/detour_calculator.dart';
import '../routing/route_models.dart';
import '../routing/route_service.dart';

import 'place_candidates.dart';
import 'place_models.dart';

class PlaceDetourService {
  final RouteService routeService;

  final DetourCalculator _calculator = const DetourCalculator();

  int _generation = 0;

  PlaceDetourService({
    required this.routeService,
  });

  void cancel() {
    _generation++;
  }

  Future<PlaceDetourStateMap> evaluate({
    required RouteResult baselineRoute,
    required List<PlaceRecommendation> places,
    int maxCandidates = defaultDetourCandidateLimit,
  }) async {
    final generation = ++_generation;

    final candidates = selectDetourCandidates(
      places,
      maxCandidates: maxCandidates,
    );

    final states = <String, RecommendationDetourState>{};

    for (final candidate in candidates) {
      if (generation != _generation) {
        break;
      }

      final result = await _calculator.evaluatePlaces(
        baselineRoute: baselineRoute,
        places: [candidate],
        routeService: routeService,
      );

      if (generation != _generation) {
        break;
      }

      states.addAll(result);
    }

    return Map<String, RecommendationDetourState>.unmodifiable(states);
  }
}
