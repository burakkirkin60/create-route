/// A plain latitude/longitude pair in degrees (WGS 84).
///
/// Kept free of Mapbox types so it can be used in pure Dart code and tests.
/// Note: Mapbox's `Position` uses the opposite order (longitude, latitude).
class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  @override
  bool operator ==(Object other) =>
      other is GeoPoint &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() => 'GeoPoint($latitude, $longitude)';
}
