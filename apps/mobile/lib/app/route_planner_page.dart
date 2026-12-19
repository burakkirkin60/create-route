import 'package:material_ui/material_ui.dart';

import '../core/config/mapbox_config.dart';
import '../features/info_bar/route_info_bar_data.dart';
import '../features/map/map_place_marker.dart';
import '../features/map/map_screen.dart';
import '../features/map/map_waypoint_marker.dart';
import '../features/map/route_end_markers.dart';
import '../features/places/place_models.dart';
import '../features/recommendations/recommendation_bottom_sheet.dart';
import '../features/recommendations/recommendation_card.dart';
import '../features/recommendations/recommendation_detour_data.dart';
import '../features/recommendations/recommendation_selection_controller.dart';
import '../features/routing/waypoint_models.dart';
import 'place_markers.dart';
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
/// When the controller has a waypoint session, each card has an add button
/// (Dev1's `RecommendationAddButton`). Adding a place recalculates
/// A -> place -> B; the new route then replaces the old one on the map and
/// in the info bar, and the place is drawn as the waypoint marker
/// (SCRUM-118). The added place's card shows a badge instead of the button;
/// adding another place replaces it (v1 allows one waypoint). If adding
/// fails, the previous route stays and a SnackBar explains it.
/// Recommendations display their calculated detour metrics when available.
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
                      // Also loading while a place is being added; the bar
                      // keeps showing the last valid route meanwhile.
                      isLoading: planner.routeStatus == LoadStatus.loading ||
                          planner.isAddingWaypoint,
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
                    waypoint: _waypointMarkerFor(planner.waypoint),
                    places: _markersFor(
                      planner.places,
                      waypointId: planner.waypoint?.id,
                    ),
                    selectedPlaceId: planner.selectedPlaceId,
                    // SCRUM-120: like a card tap, tapping the selected
                    // marker again clears the selection.
                    onPlaceTap: (id) => planner.selectPlace(
                      id == planner.selectedPlaceId ? null : id,
                    ),
                    topPadding: 24,
                    bottomPadding: 100,
                    hasAccessToken: hasMapAccessToken,
                  ),
                  _RecommendationsSheet(planner: planner),
                ],
              ),
            ),
            _WaypointErrorSnackBar(errorCount: planner.waypointErrorCount),
          ],
        ),
      ),
    );
  }
}

/// The map's view of the added place: just its position and name.
MapWaypointMarker? _waypointMarkerFor(Waypoint? waypoint) {
  if (waypoint == null) return null;
  return MapWaypointMarker(point: waypoint.coordinate, name: waypoint.name);
}

/// Shows a short SnackBar each time adding a place to the route fails
/// (when [errorCount] increases). It builds nothing itself.
class _WaypointErrorSnackBar extends StatefulWidget {
  const _WaypointErrorSnackBar({required this.errorCount});

  final int errorCount;

  /// Keeps the floating SnackBar above the collapsed recommendation sheet
  /// header (at least 72 px high) instead of covering it.
  static const bottomMargin = 96.0;

  @override
  State<_WaypointErrorSnackBar> createState() => _WaypointErrorSnackBarState();
}

class _WaypointErrorSnackBarState extends State<_WaypointErrorSnackBar> {
  @override
  void didUpdateWidget(covariant _WaypointErrorSnackBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.errorCount <= oldWidget.errorCount) return;
    // Shown after this frame; a SnackBar cannot be shown during a build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(RoutePlannerController.waypointErrorMessage),
            // Floating, so it is drawn over the sheet with a gap below it.
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              _WaypointErrorSnackBar.bottomMargin,
            ),
          ),
        );
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Map markers per places list and waypoint, so the map only redraws them
/// when the list or the added place changes, not on every rebuild (the map
/// compares the list by identity).
final Expando<({String? waypointId, List<MapPlaceMarker> markers})>
    _markerCache = Expando();

List<MapPlaceMarker> _markersFor(
  List<PlaceRecommendation> places, {
  String? waypointId,
}) {
  if (places.isEmpty) return const [];
  final cached = _markerCache[places];
  if (cached != null && cached.waypointId == waypointId) return cached.markers;
  // SCRUM-119: invalid coordinates and duplicate ids are filtered out and
  // each marker carries its name and category. SCRUM-121: the added place
  // is left out; it is already drawn as the waypoint marker.
  final markers = List<MapPlaceMarker>.unmodifiable(
    placeMarkersFor(places, waypointId: waypointId),
  );
  _markerCache[places] = (waypointId: waypointId, markers: markers);
  return markers;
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
    final places = planner.rankedPlaces;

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
              detourState: planner.detourStateFor(place.id),
              selected: place.id == selected?.id,
              isWaypoint: place.id == planner.waypoint?.id,
              selectionController: planner.waypointSelection,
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
    required this.detourState,
    required this.selected,
    required this.onTap,
    this.isWaypoint = false,
    this.selectionController,
  });

  final PlaceRecommendation place;
  final RecommendationDetourState detourState;
  final bool selected;
  final VoidCallback onTap;

  /// Whether this place is the route's current waypoint. Its card shows a
  /// badge instead of the add button.
  final bool isWaypoint;

  /// Dev1's controller for the add button; null hides the button.
  final RecommendationSelectionController? selectionController;

  static const selectedKey = Key('selected_place_card');
  static const waypointBadgeKey = Key('waypoint_badge');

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
          child: Stack(
            children: [
              RecommendationCard(
                place: place,
                detourState: detourState,
                selectionController: isWaypoint ? null : selectionController,
              ),
              if (isWaypoint)
                const Positioned(top: 8, left: 8, child: _WaypointBadge()),
            ],
          ),
        ),
      ),
    );
  }
}

/// Purple "1 Ara durak" chip on the added place's card, matching its map
/// marker.
class _WaypointBadge extends StatelessWidget {
  const _WaypointBadge();

  static const label = 'Ara durak olarak eklendi';

  @override
  Widget build(BuildContext context) {
    const stop = RouteEndpoint.waypoint;
    return Material(
      key: _SelectablePlaceCard.waypointBadgeKey,
      color: stop.color,
      elevation: 2,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 9,
              backgroundColor: Colors.white,
              child: Text(
                stop.letter,
                style: TextStyle(
                  color: stop.color,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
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
