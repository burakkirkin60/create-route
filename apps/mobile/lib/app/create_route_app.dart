import 'package:material_ui/material_ui.dart';

import '../core/config/api_config.dart';
import '../features/city_selection/city_selection_screen.dart';
import '../features/places/places_service.dart';
import '../features/places/place_detour_service.dart';
import '../features/routing/route_service.dart';
import '../features/routing/waypoint_route_session.dart';
import '../features/splash/splash_screen.dart';
import 'route_planner_page.dart';
import 'state/route_planner_controller.dart';
import 'state/route_planner_scope.dart';

/// Root widget. Owns the shared [RoutePlannerController] and the API
/// services, and keeps the controller above [MaterialApp] so every screen
/// reads the same state across navigation.
class CreateRouteApp extends StatefulWidget {
  const CreateRouteApp({
    super.key,
    this.calculateRoute,
    this.loadPlaces,
    this.loadPlaceMedia,
  });

  /// Replaces the HTTP route service; used by tests.
  final RouteCalculator? calculateRoute;

  /// Replaces the HTTP places service; used by tests.
  final RoutePlacesLoader? loadPlaces;

  /// Replaces the HTTP place media request; used by tests.
  final PlaceMediaLoader? loadPlaceMedia;

  @override
  State<CreateRouteApp> createState() => _CreateRouteAppState();
}

class _CreateRouteAppState extends State<CreateRouteApp> {
  RouteService? _routeService;
  PlacesService? _placesService;
  WaypointRouteSession? _waypointSession;
  late final RoutePlannerController _planner;

  @override
  void initState() {
    super.initState();

    var calculateRoute = widget.calculateRoute;
    if (calculateRoute == null) {
      final service = RouteService(baseUrl: apiBaseUrl);
      _routeService = service;
      calculateRoute = service.calculateRouteForSelection;
      // Recalculates A -> place -> B when a place is added (SCRUM-118).
      _waypointSession = WaypointRouteSession.withRouteService(service);
    }

    var loadPlaces = widget.loadPlaces;
    var loadPlaceMedia = widget.loadPlaceMedia;
    if (loadPlaces == null || loadPlaceMedia == null) {
      final service = PlacesService(baseUrl: apiBaseUrl);
      _placesService = service;
      loadPlaces ??= (route) => service.fetchForRoute(route);
      loadPlaceMedia ??= service.fetchMedia;
    }
    final routeService = _routeService;

    final placeDetourService = routeService == null
        ? null
        : PlaceDetourService(
            routeService: routeService,
          );

    _planner = RoutePlannerController(
      calculateRoute: calculateRoute,
      loadPlaces: loadPlaces,
      loadPlaceMedia: loadPlaceMedia,
      loadPlaceDetours: placeDetourService?.evaluate,
      cancelPlaceDetours: placeDetourService?.cancel,
      waypointSession: _waypointSession,
    );
  }

  @override
  void dispose() {
    _planner.dispose();
    _waypointSession?.dispose();
    _routeService?.close();
    _placesService?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RoutePlannerScope(
      controller: _planner,
      child: MaterialApp(
        title: 'Create Route',
        // Flow: SplashScreen -> CitySelectionScreen -> RoutePlannerPage.
        home: SplashScreen(
          // Builder gives a context below MaterialApp, so Navigator works.
          nextPage: Builder(
            builder: (context) => CitySelectionScreen(
              onSelectionChanged: _planner.updateSelection,
              onRouteRequested: (selection) async {
                _planner.updateSelection(selection);
                // Throws on failure; CitySelectionScreen shows the error.
                final route = await _planner.calculateRoute();
                if (route == null || !context.mounted) return;

                // Not awaited: the button should stop loading once the map
                // page opens, not when the user comes back.
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const RoutePlannerPage(),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
