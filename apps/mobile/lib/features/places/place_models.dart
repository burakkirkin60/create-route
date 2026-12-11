class PlaceMedia {
  final String? description;
  final String? descriptionSourceUrl;
  final String? descriptionLicense;
  final String? descriptionLicenseUrl;
  final String? descriptionLanguage;

  final String? photoUrl;
  final String? photoAuthor;
  final String? photoLicense;
  final String? photoLicenseUrl;
  final String? photoSourceUrl;

  const PlaceMedia({
    this.description,
    this.descriptionSourceUrl,
    this.descriptionLicense,
    this.descriptionLicenseUrl,
    this.descriptionLanguage,
    this.photoUrl,
    this.photoAuthor,
    this.photoLicense,
    this.photoLicenseUrl,
    this.photoSourceUrl,
  });

  factory PlaceMedia.fromJson(Map<String, dynamic> json) {
    return PlaceMedia(
      description: json['description'] as String?,
      descriptionSourceUrl: json['descriptionSourceUrl'] as String?,
      descriptionLicense: json['descriptionLicense'] as String?,
      descriptionLicenseUrl: json['descriptionLicenseUrl'] as String?,
      descriptionLanguage: json['descriptionLanguage'] as String?,
      photoUrl: json['photoUrl'] as String?,
      photoAuthor: json['photoAuthor'] as String?,
      photoLicense: json['photoLicense'] as String?,
      photoLicenseUrl: json['photoLicenseUrl'] as String?,
      photoSourceUrl: json['photoSourceUrl'] as String?,
    );
  }
}

class PlaceRecommendation {
  final String id;
  final String name;
  final double latitude;
  final double longitude;

  final String category;
  final List<String> categories;
  final String? address;

  final String? wikipedia;
  final String? wikidata;
  final String? wikimediaCommons;

  final String? attribution;
  final String? sourceLicense;
  final String? sourceUrl;

  final int distanceFromRouteMeters;
  final int distanceFromStartMeters;

  final PlaceMedia media;

  const PlaceRecommendation({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.category,
    required this.categories,
    required this.distanceFromRouteMeters,
    required this.distanceFromStartMeters,
    required this.media,
    this.address,
    this.wikipedia,
    this.wikidata,
    this.wikimediaCommons,
    this.attribution,
    this.sourceLicense,
    this.sourceUrl,
  });

  factory PlaceRecommendation.fromJson(
    Map<String, dynamic> json,
  ) {
    return PlaceRecommendation(
      id: json['id'] as String,
      name: json['name'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      category: json['category'] as String,
      categories: List<String>.unmodifiable(
        (json['categories'] as List? ?? []).whereType<String>(),
      ),
      address: json['address'] as String?,
      wikipedia: json['wikipedia'] as String?,
      wikidata: json['wikidata'] as String?,
      wikimediaCommons: json['wikimediaCommons'] as String?,
      attribution: json['attribution'] as String?,
      sourceLicense: json['sourceLicense'] as String?,
      sourceUrl: json['sourceUrl'] as String?,
      distanceFromRouteMeters: (json['distanceFromRouteMeters'] as num).toInt(),
      distanceFromStartMeters: (json['distanceFromStartMeters'] as num).toInt(),
      media: PlaceMedia.fromJson(json),
    );
  }

  /// A copy of this place with [media] (photo and description) replaced.
  PlaceRecommendation copyWithMedia(PlaceMedia media) {
    return PlaceRecommendation(
      id: id,
      name: name,
      latitude: latitude,
      longitude: longitude,
      category: category,
      categories: categories,
      distanceFromRouteMeters: distanceFromRouteMeters,
      distanceFromStartMeters: distanceFromStartMeters,
      media: media,
      address: address,
      wikipedia: wikipedia,
      wikidata: wikidata,
      wikimediaCommons: wikimediaCommons,
      attribution: attribution,
      sourceLicense: sourceLicense,
      sourceUrl: sourceUrl,
    );
  }

  bool get isHistorical => category == 'historical';

  bool get isTouristic => category == 'touristic';
}

class RoutePlacesResult {
  final List<PlaceRecommendation> places;
  final bool coverageComplete;
  final int routeLengthMeters;

  const RoutePlacesResult({
    required this.places,
    required this.coverageComplete,
    required this.routeLengthMeters,
  });

  factory RoutePlacesResult.fromJson(
    Map<String, dynamic> json,
  ) {
    return RoutePlacesResult(
      places: List<PlaceRecommendation>.unmodifiable(
        (json['places'] as List).map(
          (item) => PlaceRecommendation.fromJson(
            item as Map<String, dynamic>,
          ),
        ),
      ),
      coverageComplete: json['coverageComplete'] as bool,
      routeLengthMeters: (json['routeLengthMeters'] as num).toInt(),
    );
  }
}
