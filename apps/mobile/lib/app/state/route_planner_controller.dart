import 'dart:async';
import '../../features/places/place_candidates.dart';
import '../../features/recommendations/recommendation_detour_data.dart';
import 'package:flutter/foundation.dart';

import '../../features/city_selection/city_selection_screen.dart';
import '../../features/places/place_models.dart';
import '../../features/recommendations/recommendation_selection_controller.dart';
import '../../features/routing/route_models.dart';
import '../../features/routing/waypoint_models.dart';
import '../../features/routing/waypoint_route_session.dart';

/// Calculates a route for the selected cities.
typedef RouteCalculator = Future<RouteResult> Function(
  RouteCitySelection selection,
);

/// Loads tourist place recommendations along a calculated route.
typedef RoutePlacesLoader = Future<RoutePlacesResult> Function(
  RouteResult route,
);

/// Loads the photo and description of one place (`POST /places/media`).
typedef PlaceMediaLoader = Future<PlaceMedia> Function(
  PlaceRecommendation place,
);
typedef PlaceDetourLoader = Future<Map<String, RecommendationDetourState>>
    Function({
  required RouteResult baselineRoute,
  required List<PlaceRecommendation> places,
});

/// Progress of an asynchronous step (route or places).
enum LoadStatus { idle, loading, success, failure }

/// Shared app state for planning a trip (SCRUM-68).
///
/// Holds the selected cities, the calculated route and the tourist place
/// recommendations, so the city selection screen, the map, the info bar and
/// the recommendation sheet all read the same data. Network access is
/// injected through [RouteCalculator] and [RoutePlacesLoader], which keeps the
/// controller testable without HTTP.
///
/// With a [WaypointRouteSession], a recommended place can be added to the
/// route as a waypoint (SCRUM-118): see [waypointSelection].
class RoutePlannerController extends ChangeNotifier {
  RoutePlannerController({
    required RouteCalculator calculateRoute,
    required RoutePlacesLoader loadPlaces,
    PlaceMediaLoader? loadPlaceMedia,
    PlaceDetourLoader? loadPlaceDetours,
    VoidCallback? cancelPlaceDetours,
    WaypointRouteSession? waypointSession,
  })  : _calculateRoute = calculateRoute,
        _loadPlaces = loadPlaces,
        _loadPlaceMedia = loadPlaceMedia,
        _loadPlaceDetours = loadPlaceDetours,
        _cancelPlaceDetours = cancelPlaceDetours,
        _waypointSession = waypointSession;

  final RouteCalculator _calculateRoute;
  final RoutePlacesLoader _loadPlaces;
  final PlaceMediaLoader? _loadPlaceMedia;
  final PlaceDetourLoader? _loadPlaceDetours;
  final VoidCallback? _cancelPlaceDetours;

  /// Dev3's session that recalculates `A -> place -> B`. Without it, places
  /// cannot be added to the route.
  final WaypointRouteSession? _waypointSession;

  /// Dev1's controller behind the "Rotaya Ekle" buttons; see
  /// [waypointSelection].
  RecommendationSelectionController? _selection;

  int _waypointErrorCount = 0;

  /// Short message shown when adding a place to the route fails.
  static const waypointErrorMessage =
      'Mekân rotaya eklenemedi. Önceki rota korundu.';

  String? _startCity;
  String? _destinationCity;

  LoadStatus _routeStatus = LoadStatus.idle;
  RouteResult? _route;

  LoadStatus _placesStatus = LoadStatus.idle;
  List<PlaceRecommendation> _places = const [];
  bool _placesCoverageComplete = true;
  Map<String, RecommendationDetourState> _detourStates = {};

  int _detourRequest = 0;
  String? _selectedPlaceId;

  /// Photos and descriptions loaded so far, by place id.
  final Map<String, PlaceMedia> _media = {};

  /// Place ids whose media has been requested (running, loaded or failed).
  final Set<String> _mediaRequested = {};

  /// Place ids whose media request failed.
  final Set<String> _mediaFailed = {};

  /// Increased for every route request so late answers from an older
  /// request are ignored.
  int _generation = 0;
  bool _disposed = false;

  String? get startCity => _startCity;
  String? get destinationCity => _destinationCity;

  RouteCitySelection get selection => RouteCitySelection(
        startCity: _startCity,
        destinationCity: _destinationCity,
      );

  LoadStatus get routeStatus => _routeStatus;

  /// The current route: `A -> B`, or `A -> waypoint -> B` after a place was
  /// added. Read by the map and the info bar.
  RouteResult? get route => _route;

  /// The place added between A and B, or null. v1 allows only one; adding
  /// another place replaces it.
  Waypoint? get waypoint => _route?.activeWaypoint;

  /// Controller for the recommendation cards' add buttons (Dev1), or null
  /// when there is no route or no [WaypointRouteSession].
  ///
  /// A fresh controller is created for every new route and after every
  /// added place. Dev1's controller remembers each place it added, so
  /// reusing it would keep a replaced place marked as "added".
  RecommendationSelectionController? get waypointSelection => _selection;

  /// Whether the route is being recalculated through a place right now.
  bool get isAddingWaypoint => _selection?.isLoading ?? false;

  /// Increases on every failed attempt to add a place, so the page can show
  /// one [waypointErrorMessage] per failure.
  int get waypointErrorCount => _waypointErrorCount;

  LoadStatus get placesStatus => _placesStatus;
  List<PlaceRecommendation> get places => _places;
  List<PlaceRecommendation> get rankedPlaces => sortRecommendationsByDetour(
        _places,
        _detourStates,
      );
  RecommendationDetourState detourStateFor(String placeId) {
    return _detourStates[placeId] ?? const RecommendationDetourState.pending();
  }

  /// False when the API reported that part of the route was not searched.
  bool get placesCoverageComplete => _placesCoverageComplete;

  /// The place chosen on the map or in the recommendation sheet (SCRUM-72).
  String? get selectedPlaceId => _selectedPlaceId;

  /// The selected place, or null when nothing is selected.
  PlaceRecommendation? get selectedPlace {
    final id = _selectedPlaceId;
    if (id == null) return null;
    for (final place in _places) {
      if (place.id == id) return place;
    }
    return null;
  }

  /// Selects a place by id, or clears the selection with null. Ids that are
  /// not in the current list are ignored.
  void selectPlace(String? placeId) {
    if (placeId == _selectedPlaceId) return;
    if (placeId != null && !_places.any((place) => place.id == placeId)) {
      return;
    }
    _selectedPlaceId = placeId;
    _notify();
  }

  /// [place] with its photo and description when they have been loaded;
  /// otherwise [place] unchanged.
  PlaceRecommendation withLoadedMedia(PlaceRecommendation place) {
    final media = _media[place.id];
    return media == null ? place : place.copyWithMedia(media);
  }

  /// Whether the photo and description of [placeId] are still loading.
  bool isMediaLoading(String placeId) =>
      _mediaRequested.contains(placeId) &&
      !_media.containsKey(placeId) &&
      !_mediaFailed.contains(placeId);

  /// Starts loading the photo and description of [place] once. Cards call
  /// this when they are built, so only places the user scrolls to are
  /// requested. A failed request is not repeated for the same route.
  void ensurePlaceMedia(PlaceRecommendation place) {
    final load = _loadPlaceMedia;
    if (load == null || !_mediaRequested.add(place.id)) return;

    final generation = _generation;
    Future<PlaceMedia>.sync(() => load(place)).then(
      (media) {
        if (!_isCurrent(generation)) return;
        _media[place.id] = media;
        _notify();
      },
      onError: (Object _) {
        if (!_isCurrent(generation)) return;
        // The id stays in _mediaRequested so it is not requested again;
        // the card keeps the media it came with.
        _mediaFailed.add(place.id);
        _notify();
      },
    );
  }

  /// Stores the cities chosen on the city selection screen (SCRUM-69).
  void updateSelection(RouteCitySelection selection) {
    if (selection.startCity == _startCity &&
        selection.destinationCity == _destinationCity) {
      return;
    }
    _startCity = selection.startCity;
    _destinationCity = selection.destinationCity;
    _notify();
  }

  /// Calculates the route for the current selection (SCRUM-70).
  ///
  /// Returns the route on success, or null when a newer request replaced
  /// this one. Rethrows the calculator's error on failure, so the caller can
  /// show it. After a successful route, places are loaded in the background.
  Future<RouteResult?> calculateRoute() async {
    final generation = ++_generation;
    _cancelPlaceDetours?.call();
    final selection = this.selection;

    _routeStatus = LoadStatus.loading;
    _route = null;
    _resetPlaces();
    _replaceSelection(null);
    _notify();

    final RouteResult route;
    try {
      route = await _calculateRoute(selection);
    } catch (_) {
      if (_isCurrent(generation)) {
        _routeStatus = LoadStatus.failure;
        _notify();
      }
      rethrow;
    }

    if (!_isCurrent(generation)) return null;

    _route = route;
    _routeStatus = LoadStatus.success;
    // The new A -> B route is the base for adding a place. clearWaypoint
    // also drops a recalculation still running for the previous route.
    _waypointSession
      ?..clearWaypoint()
      ..setBaselineRoute(route);
    _replaceSelection(route);
    _notify();

    unawaited(_loadPlacesFor(route, generation));
    return route;
  }

  /// Loads the places again for the current route, e.g. after an error.
  Future<void> retryPlaces() async {
    final activeRoute = _route;

    if (activeRoute == null || _placesStatus == LoadStatus.loading) {
      return;
    }

    _cancelPlaceDetours?.call();

    final route = _waypointSession?.baselineRoute ?? activeRoute;

    await _loadPlacesFor(route, _generation);
  }

  Future<void> _loadPlacesFor(
    RouteResult route,
    int generation,
  ) async {
    final request = ++_detourRequest;
    _detourStates = const {};
    _placesStatus = LoadStatus.loading;
    _notify();

    try {
      final result = await _loadPlaces(route);

      if (!_isCurrent(generation)) return;

      _places = result.places;
      _placesCoverageComplete = result.coverageComplete;
      _placesStatus = LoadStatus.success;
      // SCRUM-121: a selection whose place is not in the new list is
      // cleared, so the map and the sheet never point at a missing place.
      final selectedId = _selectedPlaceId;
      if (selectedId != null &&
          !_places.any((place) => place.id == selectedId)) {
        _selectedPlaceId = null;
      }
    } catch (_) {
      if (!_isCurrent(generation)) return;

      // SCRUM-121: the previous places (and selection) are kept, so the map
      // keeps its last valid markers. The sheet only looks at the status
      // and shows the same error message as before. A new route still
      // starts from an empty list (see calculateRoute).
      _placesStatus = LoadStatus.failure;
    }

    _notify();

    if (_placesStatus == LoadStatus.success && _isCurrent(generation)) {
      unawaited(_loadDetoursFor(route, generation, request));
    }
  }

  Future<void> _loadDetoursFor(
    RouteResult route,
    int generation,
    int request,
  ) async {
    final loader = _loadPlaceDetours;

    if (loader == null || _places.isEmpty) return;

    final candidates = selectDetourCandidates(_places);

    if (candidates.isEmpty) return;

    _detourStates = {
      for (final place in candidates)
        place.id: const RecommendationDetourState.loading(),
    };

    _notify();

    try {
      final states = await loader(
        baselineRoute: route,
        places: candidates,
      );

      if (!_isCurrent(generation) || request != _detourRequest) {
        return;
      }

      _detourStates = Map.unmodifiable({
        for (final place in candidates)
          place.id: states[place.id] ?? const RecommendationDetourState.error(),
      });
    } catch (_) {
      if (!_isCurrent(generation) || request != _detourRequest) {
        return;
      }

      _detourStates = {
        for (final place in candidates)
          place.id: const RecommendationDetourState.error(),
      };
    }

    _notify();
  }

  /// Replaces Dev1's selection controller with a fresh one for [route] (or
  /// none for null). Its add buttons call Dev3's
  /// [WaypointRouteSession.recalculateForPlace].
  void _replaceSelection(RouteResult? route) {
    final old = _selection;
    if (old != null) {
      old.removeListener(_onSelectionChanged);
      // Disposed after the current call stack, because this may run while
      // the old controller is still notifying its listeners. Its buttons stop
      // listening when the page rebuilds with the new controller.
      scheduleMicrotask(old.dispose);
    }
    final session = _waypointSession;
    _selection = route == null || session == null || _disposed
        ? null
        : (RecommendationSelectionController(
            initialRoute: route,
            onAddPlace: session.recalculateForPlace,
          )..addListener(_onSelectionChanged));
  }

  /// Follows Dev1's controller: on success its new route becomes the current
  /// route; on failure the route stays and an error is reported.
  void _onSelectionChanged() {
    final selection = _selection;
    if (selection == null) return;
    switch (selection.status) {
      case RecommendationSelectionStatus.success:
        final updated = selection.currentRoute;
        _route = updated;
        _replaceSelection(updated);
      case RecommendationSelectionStatus.error:
        _waypointErrorCount++;
      case RecommendationSelectionStatus.loading:
      case RecommendationSelectionStatus.idle:
        break;
    }
    _notify();
  }

  void _resetPlaces() {
    _placesStatus = LoadStatus.idle;
    _detourStates = const {};
    _places = const [];
    _placesCoverageComplete = true;
    _selectedPlaceId = null;
    _media.clear();
    _mediaRequested.clear();
    _mediaFailed.clear();
  }

  bool _isCurrent(int generation) => !_disposed && generation == _generation;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelPlaceDetours?.call();
    _replaceSelection(null);
    super.dispose();
  }
}
