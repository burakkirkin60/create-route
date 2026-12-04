import 'package:flutter/material.dart';

import '../features/city_selection/city_selection_screen.dart';
import '../features/map/city_coordinates.dart';
import '../features/map/map_screen.dart';
import '../features/splash/splash_screen.dart';

class CreateRouteApp extends StatelessWidget {
  const CreateRouteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Create Route',
      // Flow: SplashScreen -> CitySelectionScreen -> MapScreen.
      // Navigation is temporary until it is agreed with Dev5.
      home: SplashScreen(
        // Builder gives a context below MaterialApp, so Navigator works.
        nextPage: Builder(
          builder: (context) => CitySelectionScreen(
            onRouteRequested: (selection) async {
              final origin = cityCoordinates[selection.startCity];
              final destination = cityCoordinates[selection.destinationCity];
              if (origin == null || destination == null) {
                // CitySelectionScreen catches this and shows an error.
                throw StateError('No coordinates for the selected cities.');
              }

              // Not awaited: the button should stop loading once the map
              // screen opens, not when the user comes back.
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      MapScreen(origin: origin, destination: destination),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
