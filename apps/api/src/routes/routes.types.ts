export interface CoordinatePoint {
  lat: number;
  lng: number;
}

export interface RouteWaypointInput {
  id: string;
  name: string;
  lat: number;
  lng: number;
}

export interface CalculateRouteRequest {
  origin: CoordinatePoint;
  destination: CoordinatePoint;
  waypoints?: RouteWaypointInput[];
}

export interface RouteLineStringGeometry {
  type: 'LineString';
  coordinates: [number, number][];
}

export interface CalculateRouteResponse {
  origin: CoordinatePoint;
  destination: CoordinatePoint;
  waypoints?: RouteWaypointInput[];
  distanceMeters: number;
  durationSeconds: number;
  geometry: RouteLineStringGeometry;
}
