import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../features/city_selection/city_selection_screen.dart';
import '../../features/places/place_models.dart';
import '../../features/routing/route_models.dart';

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

/// Progress of an asynchronous step (route or places).
enum LoadStatus { idle, loading, success, failure }

/// Shared app state for planning a trip (SCRUM-68).
///
/// Holds the selected cities, the calculated route and the tourist place
/// recommendations, so the city selection screen, the map, the info bar and
/// the recommendation sheet all read the same data. Network access is
/// injected through [RouteCalculator] and [RoutePlacesLoader], which keeps the
/// controller testable without HTTP.
class RoutePlannerController extends ChangeNotifier {
  RoutePlannerController({
    required RouteCalculator calculateRoute,
    required RoutePlacesLoader loadPlaces,
    PlaceMediaLoader? loadPlaceMedia,
  })  : _calculateRoute = calculateRoute,
        _loadPlaces = loadPlaces,
        _loadPlaceMedia = loadPlaceMedia;

  final RouteCalculator _calculateRoute;
  final RoutePlacesLoader _loadPlaces;
  final PlaceMediaLoader? _loadPlaceMedia;

  String? _startCity;
  String? _destinationCity;

  LoadStatus _routeStatus = LoadStatus.idle;
  RouteResult? _route;

  LoadStatus _placesStatus = LoadStatus.idle;
  List<PlaceRecommendation> _places = const [];
  bool _placesCoverageComplete = true;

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
  RouteResult? get route => _route;

  LoadStatus get placesStatus => _placesStatus;
  List<PlaceRecommendation> get places => _places;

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
    final selection = this.selection;

    _routeStatus = LoadStatus.loading;
    _route = null;
    _resetPlaces();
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
    _notify();

    unawaited(_loadPlacesFor(route, generation));
    return route;
  }

  /// Loads the places again for the current route, e.g. after an error.
  Future<void> retryPlaces() async {
    final route = _route;
    if (route == null || _placesStatus == LoadStatus.loading) return;
    await _loadPlacesFor(route, _generation);
  }

  Future<void> _loadPlacesFor(RouteResult route, int generation) async {
    _placesStatus = LoadStatus.loading;
    _notify();

    try {
      final result = await _loadPlaces(route);
      if (!_isCurrent(generation)) return;
      _places = result.places;
      _placesCoverageComplete = result.coverageComplete;
      _placesStatus = LoadStatus.success;
    } catch (_) {
      if (!_isCurrent(generation)) return;
      _places = const [];
      _placesStatus = LoadStatus.failure;
    }
    _notify();
  }

  void _resetPlaces() {
    _placesStatus = LoadStatus.idle;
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
    super.dispose();
  }
}
