import 'package:material_ui/material_ui.dart';

import '../core/config/mapbox_config.dart';
import '../features/info_bar/route_info_bar_data.dart';
import '../features/map/geo_point.dart';
import '../features/map/map_place_marker.dart';
import '../features/map/map_screen.dart';
import '../features/places/place_models.dart';
import '../features/recommendations/recommendation_bottom_sheet.dart';
import '../features/recommendations/recommendation_card.dart';
import '../features/recommendations/recommendation_detour_data.dart';
import 'state/route_planner_controller.dart';
import 'state/route_planner_scope.dart';

/// Map page shown after a route is calculated (SCRUM-71, SCRUM-72).
///
/// Reads the shared [RoutePlannerController]: the route goes to the map and
/// the info bar, and the places along it go to the recommendation sheet.
///
/// Places are also shown as markers on the map. Tapping a marker selects the
/// place, opens the sheet and lists its card first; tapping a card selects
/// the place and highlights its marker. Each card loads its photo and
/// description (`/places/media`) when it is first built.
///
/// Adding a place to the route and the extra time/distance per place need
/// waypoint routing in the API (SCRUM-45, SCRUM-112). Until then the cards
/// show no add button and their detour metrics stay in the pending state.
class RoutePlannerPage extends StatelessWidget {
  const RoutePlannerPage({
    super.key,
    this.hasMapAccessToken = hasMapboxAccessToken,
  });

  /// Whether a Mapbox token is available; exposed for tests.
  final bool hasMapAccessToken;

  static const backButtonKey = Key('route_planner_back');

  @override
  Widget build(BuildContext context) {
    final planner = RoutePlannerScope.of(context);
    final route = planner.route;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F3),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
              child: Row(
                children: [
                  IconButton(
                    key: backButtonKey,
                    tooltip: 'Geri',
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: RouteInfoBarData(
                      result: route,
                      isLoading: planner.routeStatus == LoadStatus.loading,
                      hasError: planner.routeStatus == LoadStatus.failure,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MapScreen(
                    origin: route?.origin,
                    destination: route?.destination,
                    originLabel: route?.originCity,
                    destinationLabel: route?.destinationCity,
                    routeGeometry: route?.geometryPoints ?? const [],
                    places: _markersFor(planner.places),
                    selectedPlaceId: planner.selectedPlaceId,
                    onPlaceTap: planner.selectPlace,
                    topPadding: 24,
                    bottomPadding: 100,
                    hasAccessToken: hasMapAccessToken,
                  ),
                  _RecommendationsSheet(planner: planner),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Map markers per places list, so the map only redraws them when the list
/// itself changes, not on every rebuild.
final Expando<List<MapPlaceMarker>> _markerCache = Expando();

List<MapPlaceMarker> _markersFor(List<PlaceRecommendation> places) {
  if (places.isEmpty) return const [];
  return _markerCache[places] ??= List.unmodifiable([
    for (final place in places)
      MapPlaceMarker(
        id: place.id,
        point: GeoPoint(place.latitude, place.longitude),
      ),
  ]);
}

class _RecommendationsSheet extends StatelessWidget {
  const _RecommendationsSheet({required this.planner});

  final RoutePlannerController planner;

  static const loadingMessage = 'Rota çevresindeki mekânlar aranıyor...';
  static const errorMessage = 'Mekân önerileri alınamadı.';
  static const emptyMessage = 'Bu rota çevresinde öneri bulunamadı.';
  static const waitingMessage =
      'Rota hazır olduğunda öneriler burada görünecek.';
  static const partialCoverageMessage =
      'Rotanın bir kısmı taranamadı; liste eksik olabilir.';

  @override
  Widget build(BuildContext context) {
    final places = planner.places;

    switch (planner.placesStatus) {
      case LoadStatus.idle:
        return _single(const _SheetMessage(text: waitingMessage));
      case LoadStatus.loading:
        return _single(
          const _SheetMessage(text: loadingMessage, loading: true),
        );
      case LoadStatus.failure:
        return _single(
          _SheetMessage(
            text: errorMessage,
            icon: Icons.error_outline,
            actionLabel: 'Tekrar dene',
            onAction: planner.retryPlaces,
          ),
        );
      case LoadStatus.success:
        if (places.isEmpty) {
          return _single(
            const _SheetMessage(text: emptyMessage, icon: Icons.info_outline),
          );
        }
        // The selected place is listed first so it is visible right away.
        final selected = planner.selectedPlace;
        final ordered = selected == null
            ? places
            : [selected, ...places.where((place) => place.id != selected.id)];
        final showCoverageNote = !planner.placesCoverageComplete;
        final offset = showCoverageNote ? 1 : 0;
        return RecommendationBottomSheet(
          revealKey: selected?.id,
          itemCount: ordered.length + offset,
          itemBuilder: (context, index) {
            if (showCoverageNote && index == 0) {
              return const _SheetMessage(
                text: partialCoverageMessage,
                icon: Icons.warning_amber_rounded,
              );
            }
            final place = ordered[index - offset];
            planner.ensurePlaceMedia(place);
            return _SelectablePlaceCard(
              key: ValueKey(place.id),
              place: planner.withLoadedMedia(place),
              selected: place.id == selected?.id,
              onTap: () => planner.selectPlace(
                place.id == selected?.id ? null : place.id,
              ),
            );
          },
        );
    }
  }

  Widget _single(Widget child) {
    return RecommendationBottomSheet(
      itemCount: 1,
      itemBuilder: (context, index) => child,
    );
  }
}

/// A recommendation card that can be tapped to select its place; the
/// selected card gets a coloured outline matching its map marker.
class _SelectablePlaceCard extends StatelessWidget {
  const _SelectablePlaceCard({
    super.key,
    required this.place,
    required this.selected,
    required this.onTap,
  });

  final PlaceRecommendation place;
  final bool selected;
  final VoidCallback onTap;

  static const selectedKey = Key('selected_place_card');

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        key: Key('place_card_${place.id}'),
        onTap: onTap,
        child: Container(
          key: selected ? selectedKey : null,
          foregroundDecoration: selected
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: MapScreen.selectedPlaceMarkerColor,
                    width: 3,
                  ),
                )
              : null,
          child: RecommendationCard(
            place: place,
            detourState: const RecommendationDetourState.pending(),
          ),
        ),
      ),
    );
  }
}

class _SheetMessage extends StatelessWidget {
  const _SheetMessage({
    required this.text,
    this.icon,
    this.loading = false,
    this.actionLabel,
    this.onAction,
  });

  final String text;
  final IconData? icon;
  final bool loading;
  final String? actionLabel;
  final VoidCallback? onAction;

  static const Color _primaryColor = Color(0xFF234638);

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          if (loading)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(icon ?? Icons.place_outlined, color: _primaryColor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: const TextStyle(color: _primaryColor)),
          ),
          if (label != null && onAction != null)
            TextButton(onPressed: onAction, child: Text(label)),
        ],
      ),
    );
  }
}
