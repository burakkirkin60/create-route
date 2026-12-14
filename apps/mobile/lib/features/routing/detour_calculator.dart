import '../places/place_models.dart';
import '../recommendations/recommendation_detour_data.dart';
import 'route_models.dart';
import 'route_service.dart';
import 'waypoint_models.dart';

typedef PlaceDetourStateMap = Map<String, RecommendationDetourState>;
typedef PlaceVisitDurationMap = Map<String, int>;

/// Compares a baseline direct route (`A -> B`) against a waypoint-updated
/// route (`A -> Waypoint -> B`) and produces Dev1-compatible detour metrics
/// while keeping sightseeing duration separate from driving duration (SCRUM-46).
class WaypointDetourComparison {
  const WaypointDetourComparison({
    required this.waypoint,
    required this.baselineRoute,
    required this.detourRoute,
    required this.extraDistanceMeters,
    required this.extraDurationSeconds,
  });

  final Waypoint waypoint;
  final RouteResult baselineRoute;
  final RouteResult detourRoute;

  /// Signed distance difference in meters (`detourRoute - baselineRoute`).
  final int extraDistanceMeters;

  /// Signed driving duration difference in seconds (`detourRoute - baselineRoute`).
  final int extraDurationSeconds;

  /// Optional sightseeing duration at [waypoint] in seconds (never added to driving time).
  int? get visitDurationSeconds => waypoint.visitDurationMinutes == null
      ? null
      : waypoint.visitDurationMinutes! * 60;

  /// Total driving distance of the updated `A -> Waypoint -> B` route in km.
  String get formattedTotalDistanceKm => detourRoute.formattedDistanceKm;

  /// Total driving duration of the updated `A -> Waypoint -> B` route.
  String get formattedTotalDuration => detourRoute.formattedDuration;

  /// Additional driving duration formatted as hours and minutes (e.g., "+1 sa 25 dk").
  String get formattedExtraDuration =>
      formatExtraDuration(extraDurationSeconds);

  /// Additional driving distance formatted in km/m (e.g., "+134.2 km").
  String get formattedExtraDistance => formatExtraDistance(extraDistanceMeters);

  /// Converts this comparison into Dev1's [RecommendationDetourMetrics] contract.
  RecommendationDetourMetrics toRecommendationDetourMetrics() {
    return RecommendationDetourMetrics(
      totalTravelDurationSeconds: detourRoute.durationSeconds,
      extraDurationSeconds: extraDurationSeconds,
      extraDistanceMeters: extraDistanceMeters,
      visitDurationSeconds: visitDurationSeconds,
    );
  }

  /// Wraps the computed metrics into a Dev1 [RecommendationDetourState].
  RecommendationDetourState toRecommendationDetourState() {
    return RecommendationDetourState.ready(toRecommendationDetourMetrics());
  }
}

/// Calculates route detour differences and ranks tourist place candidates
/// by ascending extra driving duration (SCRUM-46).
class DetourCalculator {
  const DetourCalculator();

  /// Computes signed distance and driving duration differences between
  /// [baselineRoute] (`A -> B`) and [detourRoute] (`A -> Waypoint -> B`).
  WaypointDetourComparison compare({
    required Waypoint waypoint,
    required RouteResult baselineRoute,
    required RouteResult detourRoute,
  }) {
    if (baselineRoute.distanceMeters < 0 || baselineRoute.durationSeconds < 0) {
      throw const RouteException(
        'Baseline route has negative distance or duration.',
        kind: RouteErrorKind.invalidInput,
      );
    }

    if (detourRoute.distanceMeters < 0 || detourRoute.durationSeconds < 0) {
      throw const RouteException(
        'Detour route has negative distance or duration.',
        kind: RouteErrorKind.invalidInput,
      );
    }

    final extraDistanceMeters =
        detourRoute.distanceMeters - baselineRoute.distanceMeters;
    final extraDurationSeconds =
        detourRoute.durationSeconds - baselineRoute.durationSeconds;

    return WaypointDetourComparison(
      waypoint: waypoint,
      baselineRoute: baselineRoute,
      detourRoute: detourRoute,
      extraDistanceMeters: extraDistanceMeters,
      extraDurationSeconds: extraDurationSeconds,
    );
  }

  /// Evaluates detour states for a list of [places] against [baselineRoute].
  Future<PlaceDetourStateMap> evaluatePlaces({
    required RouteResult baselineRoute,
    required List<PlaceRecommendation> places,
    required RouteService routeService,
    PlaceVisitDurationMap? visitDurationMinutesByPlaceId,
  }) async {
    final states = PlaceDetourStateMap.identity();

    for (final place in places) {
      try {
        final waypoint = Waypoint.fromPlaceRecommendation(
          place,
          visitDurationMinutes: visitDurationMinutesByPlaceId?[place.id],
        );

        final detourRoute = await routeService.calculateRouteByCoordinates(
          originCity: baselineRoute.originCity,
          destinationCity: baselineRoute.destinationCity,
          origin: baselineRoute.origin,
          destination: baselineRoute.destination,
          waypoint: waypoint,
        );

        final comparison = compare(
          waypoint: waypoint,
          baselineRoute: baselineRoute,
          detourRoute: detourRoute,
        );

        states[place.id] = comparison.toRecommendationDetourState();
      } on WaypointValidationException {
        states[place.id] = const RecommendationDetourState.error();
      } on RouteException {
        states[place.id] = const RecommendationDetourState.error();
      }
    }

    return PlaceDetourStateMap.unmodifiable(states);
  }

  /// Returns [places] sorted in ascending order of extra driving duration.
  List<PlaceRecommendation> rankPlacesByExtraDuration({
    required List<PlaceRecommendation> places,
    required PlaceDetourStateMap detourStates,
  }) {
    return sortRecommendationsByDetour(places, detourStates);
  }
}
