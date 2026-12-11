import 'package:material_ui/material_ui.dart';

import '../core/config/mapbox_config.dart';
import '../features/info_bar/route_info_bar_data.dart';
import '../features/map/map_screen.dart';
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
/// Adding a place to the route and the extra time/distance per place need
/// waypoint routing in the API (SCRUM-45). Until then the cards show no add
/// button and their detour metrics stay in the pending state.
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
                    routeGeometry: route?.geometryPoints ?? const [],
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
        final showCoverageNote = !planner.placesCoverageComplete;
        final offset = showCoverageNote ? 1 : 0;
        return RecommendationBottomSheet(
          itemCount: places.length + offset,
          itemBuilder: (context, index) {
            if (showCoverageNote && index == 0) {
              return const _SheetMessage(
                text: partialCoverageMessage,
                icon: Icons.warning_amber_rounded,
              );
            }
            final place = places[index - offset];
            return RecommendationCard(
              key: ValueKey(place.id),
              place: place,
              detourState: const RecommendationDetourState.pending(),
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
