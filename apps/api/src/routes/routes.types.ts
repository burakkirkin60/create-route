export interface CoordinatePoint {
  lat: number;
  lng: number;
}

export interface CalculateRouteRequest {
  origin: CoordinatePoint;
  destination: CoordinatePoint;
}

export interface RouteLineStringGeometry {
  type: 'LineString';
  coordinates: [number, number][];
}

export interface CalculateRouteResponse {
  origin: CoordinatePoint;
  destination: CoordinatePoint;
  distanceMeters: number;
  durationSeconds: number;
  geometry: RouteLineStringGeometry;
}