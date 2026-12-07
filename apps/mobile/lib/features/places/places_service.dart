import 'dart:convert';

import 'package:http/http.dart' as http;

import '../routing/route_models.dart';
import 'place_models.dart';

class PlacesService {
  final String baseUrl;
  final http.Client _client;
  final bool _ownsClient;

  PlacesService({
    required this.baseUrl,
    http.Client? client,
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null;
  Future<RoutePlacesResult> fetchForRoute(
    RouteResult route, {
    int radiusMeters = 5000,
    String category = 'all',
  }) {
    final coordinates = route.geometryPoints
        .map(
          (point) => [
            point.longitude,
            point.latitude,
          ],
        )
        .toList();

    return fetchAlongRoute(
      coordinates: coordinates,
      radiusMeters: radiusMeters,
      category: category,
    );
  }

  Future<RoutePlacesResult> fetchAlongRoute({
    required List<List<double>> coordinates,
    int radiusMeters = 5000,
    String category = 'all',
  }) async {
    final data = await _post(
      '/places/along-route',
      {
        'geometry': {
          'type': 'LineString',
          'coordinates': coordinates,
        },
        'radiusMeters': radiusMeters,
        'category': category,
      },
      const Duration(seconds: 120),
    );

    return RoutePlacesResult.fromJson(data);
  }

  Future<PlaceMedia> fetchMedia(
    PlaceRecommendation place,
  ) async {
    final data = await _post(
      '/places/media',
      {
        'id': place.id,
        'name': place.name,
        'latitude': place.latitude,
        'longitude': place.longitude,
        'wikipedia': place.wikipedia,
        'wikidata': place.wikidata,
        'wikimediaCommons': place.wikimediaCommons,
      },
      const Duration(seconds: 30),
    );

    return PlaceMedia.fromJson(data);
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
    Duration timeout,
  ) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl$path'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(timeout);

    if (response.statusCode != 200) {
      throw Exception(
        'Places API error: ${response.statusCode}',
      );
    }

    final decoded = jsonDecode(
      utf8.decode(response.bodyBytes),
    );

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Invalid Places API response.',
      );
    }

    return decoded;
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
