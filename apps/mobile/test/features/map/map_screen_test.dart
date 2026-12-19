import 'package:create_route/features/map/geo_point.dart';
import 'package:create_route/features/map/map_place_marker.dart';
import 'package:create_route/features/map/map_screen.dart';
import 'package:create_route/features/map/map_waypoint_marker.dart';
import 'package:create_route/features/map/place_tap_burst.dart';
import 'package:create_route/features/map/place_tap_deduper.dart';
import 'package:create_route/features/map/route_end_markers.dart';
import 'package:create_route/features/map/route_endpoint_label.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows a message instead of the map without a token', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MapScreen(hasAccessToken: false)),
    );

    expect(find.text(MapScreen.missingTokenMessage), findsOneWidget);
  });

  testWidgets('shows the missing-token message even with route points', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MapScreen(
          hasAccessToken: false,
          origin: GeoPoint(41.0082, 28.9784),
          destination: GeoPoint(39.9334, 32.8597),
        ),
      ),
    );

    expect(find.text(MapScreen.missingTokenMessage), findsOneWidget);
  });

  testWidgets('error view shows a message and calls onRetry', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MapLoadErrorView(onRetry: () => retries++)),
      ),
    );

    expect(find.text(MapLoadErrorView.message), findsOneWidget);

    await tester.tap(find.text(MapLoadErrorView.retryLabel));
    expect(retries, 1);
  });

  testWidgets('keeps the missing-token message when city labels are given', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MapScreen(
          hasAccessToken: false,
          origin: GeoPoint(39.9334, 32.8597),
          destination: GeoPoint(36.8969, 30.7133),
          originLabel: 'Ankara',
          destinationLabel: 'Antalya',
        ),
      ),
    );

    expect(find.text(MapScreen.missingTokenMessage), findsOneWidget);
    expect(find.byType(RouteEndpointLabel), findsNothing);
  });

  // Real marker taps need the native map, which does not run in widget
  // tests. The map calls RouteEndpointLabelState.show on a tap, so these
  // tests call it directly to simulate tapping A or B.
  group('A/B city label (SCRUM-117)', () {
    const ankara = GeoPoint(39.9334, 32.8597);
    const antalya = GeoPoint(36.8969, 30.7133);
    const izmir = GeoPoint(38.4237, 27.1428);
    final chip = find.byKey(RouteEndpointLabel.chipKey);

    Widget map({
      GeoPoint destination = antalya,
      String? originLabel = 'Ankara',
      String? destinationLabel = 'Antalya',
      double topPadding = 80,
    }) {
      return MaterialApp(
        home: MapScreen(
          hasAccessToken: true,
          origin: ankara,
          destination: destination,
          originLabel: originLabel,
          destinationLabel: destinationLabel,
          topPadding: topPadding,
        ),
      );
    }

    void tapEndpoint(WidgetTester tester, RouteEndpoint endpoint) {
      tester
          .state<RouteEndpointLabelState>(find.byType(RouteEndpointLabel))
          .show(endpoint);
    }

    testWidgets('is hidden until a marker is tapped', (tester) async {
      await tester.pumpWidget(map());

      expect(chip, findsNothing);
    });

    testWidgets('tapping A shows the start city below the top padding', (
      tester,
    ) async {
      await tester.pumpWidget(map(topPadding: 80));

      tapEndpoint(tester, RouteEndpoint.origin);
      await tester.pump();

      expect(find.text('Başlangıç: Ankara'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      expect(tester.getTopLeft(chip).dy, 80);
    });

    testWidgets('tapping B after A replaces the label', (tester) async {
      await tester.pumpWidget(map());

      tapEndpoint(tester, RouteEndpoint.origin);
      await tester.pump();
      tapEndpoint(tester, RouteEndpoint.destination);
      await tester.pump();

      expect(find.text('Varış: Antalya'), findsOneWidget);
      expect(find.text('Başlangıç: Ankara'), findsNothing);
      expect(chip, findsOneWidget);
    });

    testWidgets('hides itself after about 3 seconds', (tester) async {
      await tester.pumpWidget(map());

      tapEndpoint(tester, RouteEndpoint.origin);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 2900));
      expect(chip, findsOneWidget);

      await tester.pump(const Duration(milliseconds: 200));
      expect(chip, findsNothing);
    });

    testWidgets('a new tap restarts the 3 second timer', (tester) async {
      await tester.pumpWidget(map());

      tapEndpoint(tester, RouteEndpoint.origin);
      await tester.pump(const Duration(seconds: 2));
      tapEndpoint(tester, RouteEndpoint.destination);
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('Varış: Antalya'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1, milliseconds: 100));
      expect(chip, findsNothing);
    });

    testWidgets('tapping the label hides it', (tester) async {
      await tester.pumpWidget(map());

      tapEndpoint(tester, RouteEndpoint.destination);
      await tester.pump();
      await tester.tap(chip);
      await tester.pump();

      expect(chip, findsNothing);
    });

    testWidgets('a new route removes the old label', (tester) async {
      await tester.pumpWidget(map());
      tapEndpoint(tester, RouteEndpoint.destination);
      await tester.pump();
      expect(find.text('Varış: Antalya'), findsOneWidget);

      await tester.pumpWidget(
        map(destination: izmir, destinationLabel: 'İzmir'),
      );

      expect(chip, findsNothing);

      tapEndpoint(tester, RouteEndpoint.destination);
      await tester.pump();
      expect(find.text('Varış: İzmir'), findsOneWidget);
      expect(find.text('Varış: Antalya'), findsNothing);
    });

    testWidgets('shows only "Başlangıç" without a city name', (tester) async {
      await tester.pumpWidget(map(originLabel: null));

      tapEndpoint(tester, RouteEndpoint.origin);
      await tester.pump();

      expect(find.text('Başlangıç'), findsOneWidget);
    });
  });

  group('waypoint label (SCRUM-118)', () {
    final chip = find.byKey(RouteEndpointLabel.chipKey);

    Widget map(MapWaypointMarker? waypoint) {
      return MaterialApp(
        home: MapScreen(
          hasAccessToken: true,
          origin: const GeoPoint(39.9334, 32.8597),
          destination: const GeoPoint(36.8969, 30.7133),
          originLabel: 'Ankara',
          destinationLabel: 'Antalya',
          waypoint: waypoint,
        ),
      );
    }

    void tapWaypoint(WidgetTester tester) {
      tester
          .state<RouteEndpointLabelState>(find.byType(RouteEndpointLabel))
          .show(RouteEndpoint.waypoint);
    }

    const aspendos = MapWaypointMarker(
      point: GeoPoint(36.94, 31.17),
      name: 'Aspendos',
    );

    testWidgets('tapping the waypoint shows "Ara durak: <name>"', (
      tester,
    ) async {
      await tester.pumpWidget(map(aspendos));

      tapWaypoint(tester);
      await tester.pump();

      expect(find.text('Ara durak: Aspendos'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('a new waypoint removes the old label', (tester) async {
      await tester.pumpWidget(map(aspendos));
      tapWaypoint(tester);
      await tester.pump();

      await tester.pumpWidget(
        map(
          const MapWaypointMarker(
            point: GeoPoint(36.96, 30.85),
            name: 'Perge',
          ),
        ),
      );
      expect(chip, findsNothing);

      tapWaypoint(tester);
      await tester.pump();
      expect(find.text('Ara durak: Perge'), findsOneWidget);
      expect(find.text('Ara durak: Aspendos'), findsNothing);
    });

    testWidgets('removing the waypoint hides its label', (tester) async {
      await tester.pumpWidget(map(aspendos));
      tapWaypoint(tester);
      await tester.pump();

      await tester.pumpWidget(map(null));

      expect(chip, findsNothing);
    });
  });

  // Real place taps need the native map, so these tests call
  // MapScreenState.handlePlaceTap, which the marker tap listeners call.
  group('place name label (SCRUM-120)', () {
    final chip = find.byKey(RouteEndpointLabel.chipKey);
    const aspendos = MapPlaceMarker(
      id: 'p1',
      point: GeoPoint(36.94, 31.17),
      name: 'Aspendos',
      category: PlaceMarkerCategory.historical,
    );
    const kaleici = MapPlaceMarker(
      id: 'p2',
      point: GeoPoint(36.88, 30.70),
      name: 'Kaleiçi',
      category: PlaceMarkerCategory.touristic,
    );
    const market = MapPlaceMarker(
      id: 'p3',
      point: GeoPoint(36.90, 30.80),
      name: 'Çarşı',
    );
    const unnamed = MapPlaceMarker(
      id: 'p4',
      point: GeoPoint(36.91, 30.81),
      name: '  ',
    );

    Future<_PlaceMapHostState> pumpHost(WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: _PlaceMapHost(places: [aspendos, kaleici, market, unnamed]),
        ),
      );
      return _PlaceMapHost.of(tester);
    }

    void tapPlace(WidgetTester tester, String id) {
      tester.state<MapScreenState>(find.byType(MapScreen)).handlePlaceTap(id);
    }

    testWidgets('tapping a place shows its category and name', (
      tester,
    ) async {
      await pumpHost(tester);

      tapPlace(tester, 'p1');
      await tester.pump();

      expect(find.text('Tarihi mekân: Aspendos'), findsOneWidget);
      expect(
        find.descendant(of: chip, matching: find.text('H')),
        findsOneWidget,
      );
      expect(_PlaceMapHost.selected(tester), 'p1');
    });

    testWidgets('uses Turkish prefixes for each category', (tester) async {
      await pumpHost(tester);

      tapPlace(tester, 'p2');
      await tester.pump();
      expect(find.text('Turistik mekân: Kaleiçi'), findsOneWidget);

      tapPlace(tester, 'p3');
      await tester.pump();
      expect(find.text('Mekân: Çarşı'), findsOneWidget);
    });

    testWidgets('another marker replaces the label and the selection', (
      tester,
    ) async {
      await pumpHost(tester);

      tapPlace(tester, 'p1');
      await tester.pump();
      tapPlace(tester, 'p2');
      await tester.pump();

      expect(find.text('Turistik mekân: Kaleiçi'), findsOneWidget);
      expect(find.text('Tarihi mekân: Aspendos'), findsNothing);
      expect(_PlaceMapHost.selected(tester), 'p2');
    });

    testWidgets(
        'tapping the selected marker again clears label and '
        'selection', (tester) async {
      await pumpHost(tester);

      tapPlace(tester, 'p1');
      await tester.pump();
      tapPlace(tester, 'p1');
      await tester.pump();

      expect(_PlaceMapHost.selected(tester), isNull);
      expect(chip, findsNothing);
    });

    testWidgets('an unknown id shows nothing and does not throw', (
      tester,
    ) async {
      await pumpHost(tester);

      tapPlace(tester, 'missing');
      await tester.pump();

      expect(chip, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an empty name shows nothing and hides an older label', (
      tester,
    ) async {
      await pumpHost(tester);
      tapPlace(tester, 'p1');
      await tester.pump();

      tapPlace(tester, 'p4');
      await tester.pump();

      expect(chip, findsNothing);
      expect(_PlaceMapHost.selected(tester), 'p4');
    });

    testWidgets('hides itself after about 3 seconds', (tester) async {
      await pumpHost(tester);
      tapPlace(tester, 'p1');
      await tester.pump();

      await tester.pump(RouteEndpointLabel.autoHideDuration);

      expect(chip, findsNothing);
      // The selection stays; only the label hides.
      expect(_PlaceMapHost.selected(tester), 'p1');
    });

    testWidgets('selecting another place elsewhere hides the label', (
      tester,
    ) async {
      final host = await pumpHost(tester);
      tapPlace(tester, 'p1');
      await tester.pump();

      // For example a card tap in the recommendation sheet.
      host.select('p2');
      await tester.pump();

      expect(chip, findsNothing);
    });

    // Regression: tapping the selected (red) marker again made the place
    // circles disappear. One tap arrived through both the circle and the
    // letter layer and was handled inside the native tap callback, so the
    // selection toggled twice and the layers were redrawn while the
    // callback was still running.
    group('marker tap from the native layers (regression)', () {
      void layerTap(
        WidgetTester tester,
        Object? placeId, [
        PlaceTapLayer layer = PlaceTapLayer.circle,
      ]) {
        tester
            .state<MapScreenState>(find.byType(MapScreen))
            .handlePlaceAnnotationTap({'placeId': placeId}, layer: layer);
      }

      // Reports are collected for one burst window (a timer), then one
      // place is handled.
      Future<void> flushTap(WidgetTester tester) =>
          tester.pump(PlaceTapBurst.defaultWindow);

      testWidgets('is handled after the tap callback, not inside it', (
        tester,
      ) async {
        await pumpHost(tester);

        layerTap(tester, 'p1');
        expect(_PlaceMapHost.selected(tester), isNull);

        await flushTap(tester);
        expect(_PlaceMapHost.selected(tester), 'p1');
        await tester.pump(PlaceTapDeduper.defaultWindow);
      });

      testWidgets('circle and letter reporting one tap select once', (
        tester,
      ) async {
        await pumpHost(tester);

        layerTap(tester, 'p1'); // circle layer
        layerTap(tester, 'p1'); // letter layer, same physical tap
        await flushTap(tester);

        expect(_PlaceMapHost.selected(tester), 'p1');
        expect(find.text('Tarihi mekân: Aspendos'), findsOneWidget);
        await tester.pump(PlaceTapDeduper.defaultWindow);
      });

      testWidgets('tapping the selected marker again clears it once', (
        tester,
      ) async {
        await pumpHost(tester);
        layerTap(tester, 'p1');
        layerTap(tester, 'p1');
        await flushTap(tester);
        await tester.pump(PlaceTapDeduper.defaultWindow);

        // Second physical tap on the now red marker, again from both layers.
        layerTap(tester, 'p1');
        layerTap(tester, 'p1');
        await flushTap(tester);

        expect(_PlaceMapHost.selected(tester), isNull);
        expect(chip, findsNothing);
        await tester.pump(PlaceTapDeduper.defaultWindow);
      });

      // Regression: in a crowded area one tap on the red marker is also
      // reported by the neighbours under the finger. It must only clear
      // the selection, never select a neighbour.
      testWidgets(
          'a burst with the selected place and a neighbour only '
          'clears the selection', (tester) async {
        await pumpHost(tester);
        layerTap(tester, 'p1');
        await flushTap(tester);
        await tester.pump(PlaceTapDeduper.defaultWindow);
        expect(_PlaceMapHost.selected(tester), 'p1');
        final tapsBefore = _PlaceMapHost.of(tester).tapCount;

        layerTap(tester, 'p2', PlaceTapLayer.letter);
        layerTap(tester, 'p1', PlaceTapLayer.selectedCircle);
        layerTap(tester, 'p2', PlaceTapLayer.circle);
        layerTap(tester, 'p1', PlaceTapLayer.selectedLetter);
        await flushTap(tester);

        expect(_PlaceMapHost.selected(tester), isNull);
        expect(_PlaceMapHost.of(tester).tapCount, tapsBefore + 1);
        expect(chip, findsNothing);
        await tester.pump(PlaceTapDeduper.defaultWindow);
      });

      testWidgets('a burst with two neighbours selects exactly one', (
        tester,
      ) async {
        await pumpHost(tester);

        layerTap(tester, 'p1', PlaceTapLayer.circle);
        layerTap(tester, 'p2', PlaceTapLayer.circle);
        layerTap(tester, 'p2', PlaceTapLayer.letter);
        layerTap(tester, 'p1', PlaceTapLayer.letter);
        await flushTap(tester);

        // The letter layer is on top; p2's letter was reported first.
        expect(_PlaceMapHost.of(tester).tapCount, 1);
        expect(_PlaceMapHost.selected(tester), 'p2');
        expect(find.text('Turistik mekân: Kaleiçi'), findsOneWidget);
        await tester.pump(PlaceTapDeduper.defaultWindow);
      });

      testWidgets(
          'two taps further apart than the burst window are both '
          'handled', (tester) async {
        await pumpHost(tester);

        layerTap(tester, 'p1');
        await tester.pump(const Duration(milliseconds: 100));
        layerTap(tester, 'p2');
        await tester.pump(const Duration(milliseconds: 100));

        expect(_PlaceMapHost.of(tester).tapCount, 2);
        expect(_PlaceMapHost.selected(tester), 'p2');
        await tester.pump(PlaceTapDeduper.defaultWindow);
      });

      // Regression: the selected circle and letter are moved from place to
      // place, and their customData kept naming the first selected place.
      // A tap on the red marker after A -> B selected A again.
      group('moved selected marker with stale data', () {
        void selectedLayerTap(WidgetTester tester, String staleId) {
          layerTap(tester, staleId, PlaceTapLayer.selectedCircle);
          layerTap(tester, staleId, PlaceTapLayer.selectedLetter);
        }

        Future<void> selectByTap(WidgetTester tester, String id) async {
          layerTap(tester, id, PlaceTapLayer.circle);
          layerTap(tester, id, PlaceTapLayer.letter);
          await flushTap(tester);
          await tester.pump(PlaceTapDeduper.defaultWindow);
        }

        testWidgets('A -> B, then tapping the red marker clears, never A', (
          tester,
        ) async {
          await pumpHost(tester);
          await selectByTap(tester, 'p1');
          await selectByTap(tester, 'p2');
          expect(_PlaceMapHost.selected(tester), 'p2');

          // The selected layers still carry A's id.
          selectedLayerTap(tester, 'p1');
          await flushTap(tester);

          expect(_PlaceMapHost.selected(tester), isNull);
          expect(find.text('Tarihi mekân: Aspendos'), findsNothing);
          expect(chip, findsNothing);
          await tester.pump(PlaceTapDeduper.defaultWindow);
        });

        testWidgets('stale data together with a neighbour still clears', (
          tester,
        ) async {
          await pumpHost(tester);
          await selectByTap(tester, 'p1');
          await selectByTap(tester, 'p2');

          layerTap(tester, 'p1', PlaceTapLayer.circle); // real neighbour A
          selectedLayerTap(tester, 'p1');
          await flushTap(tester);

          expect(_PlaceMapHost.selected(tester), isNull);
          await tester.pump(PlaceTapDeduper.defaultWindow);
        });

        testWidgets('A -> B -> C moves the selection each time', (
          tester,
        ) async {
          await pumpHost(tester);
          await selectByTap(tester, 'p1');
          await selectByTap(tester, 'p2');
          await selectByTap(tester, 'p3');
          expect(_PlaceMapHost.selected(tester), 'p3');
          expect(find.text('Mekân: Çarşı'), findsOneWidget);

          selectedLayerTap(tester, 'p1');
          await flushTap(tester);

          expect(_PlaceMapHost.selected(tester), isNull);
          await tester.pump(PlaceTapDeduper.defaultWindow);
        });

        testWidgets('a selected-layer tap with nothing selected is ignored',
            (tester) async {
          await pumpHost(tester);

          selectedLayerTap(tester, 'p1');
          await flushTap(tester);

          expect(_PlaceMapHost.of(tester).tapCount, 0);
          expect(_PlaceMapHost.selected(tester), isNull);
        });
      });

      // Regression (SCRUM-121): a tap on "A" (or the waypoint "1") was also
      // reported by a place marker underneath; ~80 ms later that place got
      // selected, replacing the label and moving the camera.
      group('A/B and waypoint markers win the tap', () {
        void stopTap(WidgetTester tester, RouteEndpoint endpoint) {
          tester
              .state<MapScreenState>(find.byType(MapScreen))
              .handleStopAnnotationTap(endpoint.customData);
        }

        testWidgets('place reports before and after an A tap are dropped', (
          tester,
        ) async {
          await pumpHost(tester);

          layerTap(tester, 'p1', PlaceTapLayer.circle);
          stopTap(tester, RouteEndpoint.origin);
          layerTap(tester, 'p1', PlaceTapLayer.letter);
          await flushTap(tester);
          await tester.pump(PlaceTapDeduper.defaultWindow);

          expect(_PlaceMapHost.of(tester).tapCount, 0);
          expect(_PlaceMapHost.selected(tester), isNull);
          expect(find.text('Başlangıç: Ankara'), findsOneWidget);
        });

        testWidgets('a waypoint tap keeps the selection and its label', (
          tester,
        ) async {
          await pumpHost(tester);
          layerTap(tester, 'p2');
          await flushTap(tester);
          await tester.pump(PlaceTapDeduper.defaultWindow);
          expect(_PlaceMapHost.selected(tester), 'p2');

          // The selected marker sits under the waypoint "1".
          layerTap(tester, 'p2', PlaceTapLayer.selectedCircle);
          stopTap(tester, RouteEndpoint.waypoint);
          await flushTap(tester);

          expect(_PlaceMapHost.selected(tester), 'p2');
          expect(find.text('Ara durak'), findsOneWidget);
          expect(find.text('Turistik mekân: Kaleiçi'), findsNothing);
        });

        testWidgets('a later tap on a place still works', (tester) async {
          await pumpHost(tester);

          stopTap(tester, RouteEndpoint.origin);
          await flushTap(tester);
          layerTap(tester, 'p1');
          await flushTap(tester);

          expect(_PlaceMapHost.selected(tester), 'p1');
          expect(find.text('Tarihi mekân: Aspendos'), findsOneWidget);
          await tester.pump(PlaceTapDeduper.defaultWindow);
        });
      });

      testWidgets('ignores taps without a place id', (tester) async {
        await pumpHost(tester);

        layerTap(tester, null);
        layerTap(tester, 42);
        await flushTap(tester);

        expect(_PlaceMapHost.selected(tester), isNull);
        expect(tester.takeException(), isNull);
      });

      testWidgets('a tap after the map is gone does nothing', (tester) async {
        await pumpHost(tester);

        layerTap(tester, 'p1');
        await tester.pumpWidget(const SizedBox());
        await flushTap(tester);

        expect(tester.takeException(), isNull);
      });
    });

    testWidgets('an A/B tap replaces a place label', (tester) async {
      await pumpHost(tester);
      tapPlace(tester, 'p1');
      await tester.pump();

      tester
          .state<RouteEndpointLabelState>(find.byType(RouteEndpointLabel))
          .show(RouteEndpoint.origin);
      await tester.pump();

      expect(find.text('Başlangıç: Ankara'), findsOneWidget);
      expect(find.text('Tarihi mekân: Aspendos'), findsNothing);
    });
  });
}

/// Holds the selected place the way RoutePlannerPage does: a tap on the
/// selected marker clears it, any other tap selects the tapped place.
class _PlaceMapHost extends StatefulWidget {
  const _PlaceMapHost({required this.places});

  final List<MapPlaceMarker> places;

  static _PlaceMapHostState of(WidgetTester tester) =>
      tester.state<_PlaceMapHostState>(find.byType(_PlaceMapHost));

  static String? selected(WidgetTester tester) => of(tester).selectedId;

  @override
  State<_PlaceMapHost> createState() => _PlaceMapHostState();
}

class _PlaceMapHostState extends State<_PlaceMapHost> {
  String? selectedId;

  /// How many times the map reported a place tap.
  int tapCount = 0;

  void select(String? id) => setState(() => selectedId = id);

  @override
  Widget build(BuildContext context) {
    return MapScreen(
      hasAccessToken: true,
      origin: const GeoPoint(39.9334, 32.8597),
      destination: const GeoPoint(36.8969, 30.7133),
      originLabel: 'Ankara',
      destinationLabel: 'Antalya',
      places: widget.places,
      selectedPlaceId: selectedId,
      onPlaceTap: (id) {
        tapCount++;
        select(id == selectedId ? null : id);
      },
    );
  }
}
