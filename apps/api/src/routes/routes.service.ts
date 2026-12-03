import {
  BadGatewayException,
  BadRequestException,
  Injectable,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  CalculateRouteRequest,
  CalculateRouteResponse,
  CoordinatePoint,
} from './routes.types.js';

interface MapboxDirectionsResponse {
  code?: string;
  message?: string;
  routes?: Array<{
    distance?: number;
    duration?: number;
    geometry?: {
      type?: string;
      coordinates?: unknown;
    };
  }>;
}

@Injectable()
export class RoutesService {
  constructor(private readonly configService: ConfigService) {}

  async calculateRoute(
    payload: CalculateRouteRequest,
  ): Promise<CalculateRouteResponse> {
    this.validateRequest(payload);

    const token = this.configService.get<string>('MAPBOX_ACCESS_TOKEN')?.trim();
    if (!token) {
      throw new ServiceUnavailableException(
        'Mapbox access token is not configured on the server.',
      );
    }

    const { origin, destination } = payload;
    const coordinatesParam = `${origin.lng},${origin.lat};${destination.lng},${destination.lat}`;
    const url = new URL(
      `https://api.mapbox.com/directions/v5/mapbox/driving/${coordinatesParam}`,
    );
    url.searchParams.set('geometries', 'geojson');
    url.searchParams.set('overview', 'full');
    url.searchParams.set('access_token', token);

    let response: Response;
    try {
      response = await fetch(url.toString(), {
        method: 'GET',
        signal: AbortSignal.timeout(10000),
      });
    } catch {
      throw new BadGatewayException(
        'Unable to reach Mapbox Directions API.',
      );
    }

    if (!response.ok) {
      throw new BadGatewayException(
        `Mapbox Directions API returned HTTP ${response.status}.`,
      );
    }

    let rawData: unknown;
    try {
      rawData = await response.json();
    } catch {
      throw new BadGatewayException(
        'Mapbox Directions API returned invalid JSON.',
      );
    }

    return this.parseMapboxResponse(rawData, origin, destination);
  }

  parseMapboxResponse(
    rawData: unknown,
    origin: CoordinatePoint,
    destination: CoordinatePoint,
  ): CalculateRouteResponse {
    if (!rawData || typeof rawData !== 'object') {
      throw new BadGatewayException('Unexpected routing response format.');
    }

    const data = rawData as MapboxDirectionsResponse;
    if (data.code && data.code !== 'Ok') {
      throw new BadRequestException(
        data.message ?? `Routing failed with code: ${data.code}`,
      );
    }

    const firstRoute = Array.isArray(data.routes) ? data.routes[0] : undefined;
    if (!firstRoute) {
      throw new BadRequestException(
        'No driving route found between the selected coordinates.',
      );
    }

    const distance = firstRoute.distance;
    const duration = firstRoute.duration;
    const rawCoordinates = firstRoute.geometry?.coordinates;

    if (
      typeof distance !== 'number' ||
      !Number.isFinite(distance) ||
      typeof duration !== 'number' ||
      !Number.isFinite(duration) ||
      !Array.isArray(rawCoordinates) ||
      rawCoordinates.length < 2
    ) {
      throw new BadGatewayException(
        'Routing response is missing distance, duration, or geometry.',
      );
    }

    const coordinates: [number, number][] = rawCoordinates.map((point) => {
      if (
        !Array.isArray(point) ||
        point.length < 2 ||
        typeof point[0] !== 'number' ||
        typeof point[1] !== 'number' ||
        !Number.isFinite(point[0]) ||
        !Number.isFinite(point[1])
      ) {
        throw new BadGatewayException('Invalid coordinate pair in route geometry.');
      }
      return [point[0], point[1]];
    });

    return {
      origin,
      destination,
      distanceMeters: Math.round(distance),
      durationSeconds: Math.round(duration),
      geometry: {
        type: 'LineString',
        coordinates,
      },
    };
  }

  private validateRequest(payload: CalculateRouteRequest): void {
    if (!payload || typeof payload !== 'object') {
      throw new BadRequestException('Request body is required.');
    }

    this.validateCoordinate(payload.origin, 'origin');
    this.validateCoordinate(payload.destination, 'destination');

    if (
      payload.origin.lat === payload.destination.lat &&
      payload.origin.lng === payload.destination.lng
    ) {
      throw new BadRequestException(
        'Origin and destination coordinates cannot be identical.',
      );
    }
  }

  private validateCoordinate(
    point: CoordinatePoint | undefined,
    label: string,
  ): void {
    if (
      !point ||
      typeof point.lat !== 'number' ||
      typeof point.lng !== 'number' ||
      !Number.isFinite(point.lat) ||
      !Number.isFinite(point.lng) ||
      point.lat < -90 ||
      point.lat > 90 ||
      point.lng < -180 ||
      point.lng > 180
    ) {
      throw new BadRequestException(
        `Invalid ${label} coordinates: expected valid lat (-90..90) and lng (-180..180).`,
      );
    }
  }
}