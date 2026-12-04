import 'package:flutter/widgets.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'app/create_route_app.dart';
import 'core/config/mapbox_config.dart';

void main() {
  // Required before calling plugins such as Mapbox ahead of runApp.
  WidgetsFlutterBinding.ensureInitialized();

  // Set the Mapbox token once, before any map widget is created. Without a
  // token the app still starts; MapScreen shows a message instead of a map.
  if (hasMapboxAccessToken) {
    MapboxOptions.setAccessToken(mapboxAccessToken);
  }

  runApp(const CreateRouteApp());
}
