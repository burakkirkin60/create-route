import 'package:flutter/foundation.dart';

import '../map/geo_point.dart';
import '../places/place_models.dart';
import '../recommendations/recommendation_detour_data.dart';
import 'detour_calculator.dart';
import 'route_models.dart';
import 'route_service.dart';
import 'waypoint_models.dart';

/// Function signature used to execute a validated [RouteWaypointPlan].
typedef PlannedRouteExecutor = Future<RouteResult> Function(
  RouteWaypointPlan plan,
);

/// Manages waypoint selection, route recalculation, detour metrics, error
/// recovery, and concurrency control while preserving the last valid route
/// (SCRUM-45, SCRUM-46, SCRUM-47).
class WaypointRouteSession extends ChangeNotifier {
  WaypointRouteSession({
    required PlannedRouteExecutor executePlan,
    DetourCalculator detourCalculator = const DetourCalculator(),
  })  : _executePlan = executePlan,
        _detourCalculator = detourCalculator;

  /// Convenience factory wired directly to [RouteService].
  factory WaypointRouteSession.withRouteService(
    RouteService routeService, {
    DetourCalculator detourCalculator = const DetourCalculator(),
  }) {
    return WaypointRouteSession(
      executePlan: routeService.calculateRouteWithPlan,
      detourCalculator: detourCalculator,
    );
  }

  final PlannedRouteExecutor _executePlan;
  final DetourCalculator _detourCalculator;

  RouteResult? _baselineRoute;
  RouteResult? _activeRoute;
  Waypoint? _activeWaypoint;
  WaypointDetourComparison? _activeDetourComparison;

  bool _isCalculating = false;
  String? _errorMessage;
  RouteErrorKind? _errorKind;

  int _requestGeneration = 0;
  String? _inFlightSignature;
  Future<RouteResult?>? _inFlightFuture;

  /// Original `A -> B` route without intermediate stops.
  RouteResult? get baselineRoute => _baselineRoute;

  /// Latest valid route (`A -> B` or `A -> Waypoint -> B`). Preserved when a
  /// recalculation fails so map rendering and Info Bar never lose valid data.
  RouteResult? get activeRoute => _activeRoute;

  /// Currently applied waypoint, or `null` when viewing the direct route.
  Waypoint? get activeWaypoint => _activeWaypoint;

  /// Detour distance/duration comparison for [activeWaypoint], if active.
  WaypointDetourComparison? get activeDetourComparison =>
      _activeDetourComparison;

  /// Dev1-compatible detour metrics for [activeWaypoint], if active.
  RecommendationDetourMetrics? get activeDetourMetrics =>
      _activeDetourComparison?.toRecommendationDetourMetrics();

  bool get isCalculating => _isCalculating;
  String? get errorMessage => _errorMessage;
  RouteErrorKind? get errorKind => _errorKind;
  bool get hasError => _errorMessage != null;

  /// Sets or replaces the baseline `A -> B` route.
  void setBaselineRoute(RouteResult route) {
    _baselineRoute = route;
    _activeRoute = route;
    _activeWaypoint = null;
    _activeDetourComparison = null;
    _errorMessage = null;
    _errorKind = null;
    notifyListeners();
  }

  /// Adapter matching Dev1's `RecommendationRouteUpdater` signature (`SCRUM-112`),
  /// allowing Dev5 to wire `RecommendationSelectionController` directly to this
  /// session without extra glue code.
  Future<RouteResult> recalculateForPlace(
    PlaceRecommendation place,
    RouteResult currentRoute,
  ) async {
    if (_baselineRoute == null) {
      setBaselineRoute(currentRoute);
    }
    final updated = await applyPlaceAsWaypoint(place);
    if (updated != null) {
      return updated;
    }
    throw RouteException(
      _errorMessage ?? 'Unable to recalculate route through ${place.name}.',
      kind: _errorKind ?? RouteErrorKind.serverError,
    );
  }

  /// Adds or replaces [place] as the active waypoint on top of [baselineRoute]
  /// and recalculates `A -> Waypoint -> B`.
  Future<RouteResult?> applyPlaceAsWaypoint(
    PlaceRecommendation place, {
    int? visitDurationMinutes,
  }) async {
    final Waypoint waypoint;
    try {
      waypoint = Waypoint.fromPlaceRecommendation(
        place,
        visitDurationMinutes: visitDurationMinutes,
      );
    } on WaypointValidationException catch (error) {
      _recordFailure(error.message, RouteErrorKind.invalidInput);
      return null;
    }

    return applyWaypoint(waypoint);
  }

  /// Adds or replaces [waypoint] on top of [baselineRoute] and recalculates
  /// `A -> Waypoint -> B`.
  ///
  /// - Deduplicates identical concurrent requests.
  /// - Ignores stale responses if a newer request is started.
  /// - Preserves [_activeRoute] and [_activeWaypoint] on any validation,
  ///   network, timeout, or no-route error.
  Future<RouteResult?> applyWaypoint(Waypoint waypoint) async {
    final baseline = _baselineRoute;
    if (baseline == null) {
      _recordFailure(
        'Baseline route must be calculated before adding a waypoint.',
        RouteErrorKind.invalidInput,
      );
      return null;
    }

    if (_activeWaypoint?.id == waypoint.id &&
        _activeRoute != null &&
        !_isCalculating) {
      return _activeRoute;
    }

    final RouteWaypointPlan plan;
    try {
      plan = RouteWaypointPlan(
        originCity: baseline.originCity,
        destinationCity: baseline.destinationCity,
        origin: baseline.origin,
        destination: baseline.destination,
        waypoints: <Waypoint>[waypoint],
      );
    } on WaypointValidationException catch (error) {
      _recordFailure(error.message, RouteErrorKind.invalidInput);
      return null;
    }

    final signature = _buildPlanSignature(plan);
    if (_inFlightSignature == signature && _inFlightFuture != null) {
      return _inFlightFuture!;
    }

    final generation = ++_requestGeneration;
    _isCalculating = true;
    _errorMessage = null;
    _errorKind = null;
    _inFlightSignature = signature;
    notifyListeners();

    final future = _runRecalculation(
      plan: plan,
      waypoint: waypoint,
      baseline: baseline,
      generation: generation,
    );
    _inFlightFuture = future;
    return future;
  }

  /// Removes the active waypoint and restores the baseline `A -> B` route
  /// without needing an extra network call.
  void clearWaypoint() {
    final baseline = _baselineRoute;
    _requestGeneration += 1;
    _inFlightSignature = null;
    _inFlightFuture = null;
    _isCalculating = false;
    _activeWaypoint = null;
    _activeDetourComparison = null;
    _errorMessage = null;
    _errorKind = null;
    if (baseline != null) {
      _activeRoute = baseline;
    }
    notifyListeners();
  }

  Future<RouteResult?> _runRecalculation({
    required RouteWaypointPlan plan,
    required Waypoint waypoint,
    required RouteResult baseline,
    required int generation,
  }) async {
    try {
      final recalculated = await _executePlan(plan);
      if (generation != _requestGeneration) {
        return null;
      }

      final comparison = _detourCalculator.compare(
        waypoint: waypoint,
        baselineRoute: baseline,
        detourRoute: recalculated,
      );

      _activeRoute = recalculated;
      _activeWaypoint = waypoint;
      _activeDetourComparison = comparison;
      _errorMessage = null;
      _errorKind = null;
      return recalculated;
    } on RouteException catch (error) {
      if (generation == _requestGeneration) {
        _recordFailure(
          _toUserFriendlyErrorMessage(error),
          error.kind,
          notify: false,
        );
      }
      return null;
    } catch (_) {
      if (generation == _requestGeneration) {
        _recordFailure(
          'Rota yeniden hesaplanirken beklenmeyen bir hata olustu. Mevcut rota korundu.',
          RouteErrorKind.serverError,
          notify: false,
        );
      }
      return null;
    } finally {
      if (generation == _requestGeneration) {
        _isCalculating = false;
        _inFlightSignature = null;
        _inFlightFuture = null;
        notifyListeners();
      }
    }
  }

  void _recordFailure(
    String message,
    RouteErrorKind kind, {
    bool notify = true,
  }) {
    _errorMessage = message;
    _errorKind = kind;
    if (notify) {
      notifyListeners();
    }
  }

  String _toUserFriendlyErrorMessage(RouteException error) {
    switch (error.kind) {
      case RouteErrorKind.invalidInput:
        return 'Secilen ara durak koordinatlari gecersiz: ${error.message}';
      case RouteErrorKind.noRouteFound:
        return 'Secilen ara durak uzerinden karayolu rotasi bulunamadi. Mevcut rota korundu.';
      case RouteErrorKind.timeout:
        return 'Rota hesaplama istegi zaman asimina ugradi. Lutfen tekrar deneyin.';
      case RouteErrorKind.network:
        return 'Sunucuya baglanilamadi. Internet baglantinizi kontrol edin.';
      case RouteErrorKind.rateLimited:
        return 'Cok fazla rota istegi gonderildi. Lutfen kisa sure sonra tekrar deneyin.';
      case RouteErrorKind.unauthorized:
        return 'Rota servisi yetkilendirme hatasi olustu.';
      case RouteErrorKind.serverError:
      case RouteErrorKind.malformedResponse:
        return 'Rota servisi gecici bir hata dondurdu. Mevcut rota korundu.';
    }
  }

  String _buildPlanSignature(RouteWaypointPlan plan) {
    final wp = plan.activeWaypoint;
    final GeoPoint o = plan.origin;
    final GeoPoint d = plan.destination;
    return '${o.latitude},${o.longitude}->${wp?.id}:${wp?.latitude},${wp?.longitude}->${d.latitude},${d.longitude}';
  }
}
