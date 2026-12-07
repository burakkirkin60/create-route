import 'package:flutter/foundation.dart';

import '../places/place_models.dart';
import '../routing/route_models.dart';

/// Integration callback for SCRUM-112.
/// Dev5 supplies the actual route recalculation implementation.
typedef RecommendationRouteUpdater = Future<RouteResult> Function(
  PlaceRecommendation place,
  RouteResult currentRoute,
);

enum RecommendationSelectionStatus {
  idle,
  loading,
  success,
  error,
}

/// Manages recommendation selection without performing
/// routing calculations directly.
class RecommendationSelectionController extends ChangeNotifier {
  RecommendationSelectionController({
    required RouteResult initialRoute,
    required RecommendationRouteUpdater onAddPlace,
  })  : _currentRoute = initialRoute,
        _onAddPlace = onAddPlace;

  final RecommendationRouteUpdater _onAddPlace;

  RouteResult _currentRoute;

  RecommendationSelectionStatus _status = RecommendationSelectionStatus.idle;

  final Set<String> _addedPlaceIds = <String>{};

  String? _selectedPlaceId;

  bool _disposed = false;

  RouteResult get currentRoute => _currentRoute;

  RecommendationSelectionStatus get status => _status;

  String? get selectedPlaceId => _selectedPlaceId;

  bool get isLoading => _status == RecommendationSelectionStatus.loading;

  bool get hasError => _status == RecommendationSelectionStatus.error;

  bool isAdded(String placeId) => _addedPlaceIds.contains(placeId);

  bool isAdding(String placeId) => isLoading && _selectedPlaceId == placeId;

  bool _isValidPlace(PlaceRecommendation place) {
    return place.id.trim().isNotEmpty &&
        place.latitude.isFinite &&
        place.longitude.isFinite &&
        place.latitude >= -90 &&
        place.latitude <= 90 &&
        place.longitude >= -180 &&
        place.longitude <= 180;
  }

  bool _isValidRoute(RouteResult route) {
    return route.distanceMeters >= 0 &&
        route.durationSeconds >= 0 &&
        route.geometryPoints.length >= 2;
  }

  /// Returns true only after a valid route update succeeds.
  ///
  /// Duplicate and concurrent requests are ignored.
  /// Failed updates preserve the current route.
  Future<bool> addPlace(
    PlaceRecommendation place,
  ) async {
    if (_disposed || isLoading || isAdded(place.id)) {
      return false;
    }

    _selectedPlaceId = place.id;

    if (!_isValidPlace(place)) {
      _status = RecommendationSelectionStatus.error;
      notifyListeners();
      return false;
    }

    _status = RecommendationSelectionStatus.loading;
    notifyListeners();

    try {
      final updatedRoute = await _onAddPlace(
        place,
        _currentRoute,
      );

      if (_disposed) {
        return false;
      }

      if (!_isValidRoute(updatedRoute)) {
        throw StateError('Invalid updated route.');
      }

      _currentRoute = updatedRoute;
      _addedPlaceIds.add(place.id);

      _status = RecommendationSelectionStatus.success;
      notifyListeners();

      return true;
    } catch (_) {
      if (_disposed) {
        return false;
      }

      _status = RecommendationSelectionStatus.error;
      notifyListeners();

      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
