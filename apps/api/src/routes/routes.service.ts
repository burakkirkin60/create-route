import {
  BadGatewayException,
  BadRequestException,
  GatewayTimeoutException,
  HttpException,
  HttpStatus,
  Injectable,
  ServiceUnavailableException,
  UnprocessableEntityException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  CalculateRouteRequest,
  CalculateRouteResponse,
  CoordinatePoint,
  RouteWaypointInput,
} from './routes.types.js';

const MAX_SUPPORTED_WAYPOINTS_V1 = 1;
const MAPBOX_TIMEOUT_MS = 15000;
const MAPBOX_MAX_ATTEMPTS = 2;
const MAPBOX_RETRY_DELAY_MS = 300;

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
    const waypoints = payload.waypoints ?? [];
    const url = this.buildMapboxDirectionsUrl(
      origin,
      destination,
      waypoints,
      token,
    );

    const response = await this.fetchWithRetry(url.toString());

    if (!response.ok) {
      if (response.status === 401 || response.status === 403) {
        throw new ServiceUnavailableException(
          'Routing provider authentication failed.',
        );
      }
      if (response.status === 429) {
        throw new HttpException(
          'Routing provider rate limit exceeded. Please try again shortly.',
          HttpStatus.TOO_MANY_REQUESTS,
        );
      }
      if (response.status === 422) {
        throw new UnprocessableEntityException(
          'No drivable route found through the selected waypoint.',
        );
      }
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

    return this.parseMapboxResponse(rawData, origin, destination, waypoints);
  }

  private async fetchWithRetry(url: string): Promise<Response> {
    let lastError: unknown;
    for (let attempt = 1; attempt <= MAPBOX_MAX_ATTEMPTS; attempt++) {
      try {
        return await fetch(url, {
          method: 'GET',
          signal: AbortSignal.timeout(MAPBOX_TIMEOUT_MS),
        });
      } catch (error) {
        lastError = error;
        if (attempt < MAPBOX_MAX_ATTEMPTS) {
          await new Promise((resolve) =>
            setTimeout(resolve, MAPBOX_RETRY_DELAY_MS),
          );
        }
      }
    }

    if (lastError instanceof Error && lastError.name === 'TimeoutError') {
      throw new GatewayTimeoutException(
        'Mapbox Directions API request timed out.',
      );
    }
    throw new BadGatewayException(
      'Unable to reach Mapbox Directions API.',
    );
  }

  buildMapboxDirectionsUrl(
    origin: CoordinatePoint,
    destination: CoordinatePoint,
    waypoints: RouteWaypointInput[],
    token: string,
  ): URL {
    const orderedPoints: CoordinatePoint[] = [
      origin,
      ...waypoints.map((wp) => ({ lat: wp.lat, lng: wp.lng })),
      destination,
    ];
    const coordinatesParam = orderedPoints
      .map((point) => `${point.lng},${point.lat}`)
      .join(';');

    const url = new URL(
      `https://api.mapbox.com/directions/v5/mapbox/driving/${coordinatesParam}`,
    );
    url.searchParams.set('geometries', 'geojson');
    url.searchParams.set('overview', 'full');
    url.searchParams.set('access_token', token);
    return url;
  }

  parseMapboxResponse(
    rawData: unknown,
    origin: CoordinatePoint,
    destination: CoordinatePoint,
    waypoints: RouteWaypointInput[] = [],
  ): CalculateRouteResponse {
    if (!rawData || typeof rawData !== 'object') {
      throw new BadGatewayException('Unexpected routing response format.');
    }

    const data = rawData as MapboxDirectionsResponse;
    if (data.code && data.code !== 'Ok') {
      if (data.code === 'NoRoute' || data.code === 'NoSegment') {
        throw new UnprocessableEntityException(
          data.message ??
            'No driving route found between the selected coordinates.',
        );
      }
      throw new BadRequestException(
        data.message ?? `Routing failed with code: ${data.code}`,
      );
    }

    const firstRoute = Array.isArray(data.routes) ? data.routes[0] : undefined;
    if (!firstRoute) {
      throw new UnprocessableEntityException(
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
        throw new BadGatewayException(
          'Invalid coordinate pair in route geometry.',
        );
      }
      return [point[0], point[1]];
    });

    return {
      origin,
      destination,
      ...(waypoints.length > 0 ? { waypoints } : {}),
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

    if (this.areSameCoordinates(payload.origin, payload.destination)) {
      throw new BadRequestException(
        'Origin and destination coordinates cannot be identical.',
      );
    }

    if (payload.waypoints === undefined) {
      return;
    }

    if (!Array.isArray(payload.waypoints)) {
      throw new BadRequestException('Waypoints must be an array.');
    }

    if (payload.waypoints.length > MAX_SUPPORTED_WAYPOINTS_V1) {
      throw new BadRequestException(
        `Version 1 supports at most ${MAX_SUPPORTED_WAYPOINTS_V1} waypoint.`,
      );
    }

    const seenIds = new Set<string>();
    for (let index = 0; index < payload.waypoints.length; index++) {
      const wp = payload.waypoints[index];
      if (!wp || typeof wp !== 'object') {
        throw new BadRequestException(`Waypoint at index ${index} is invalid.`);
      }
      if (typeof wp.id !== 'string' || wp.id.trim().length === 0) {
        throw new BadRequestException(
          `Waypoint at index ${index} must have a non-empty id.`,
        );
      }
      if (typeof wp.name !== 'string' || wp.name.trim().length === 0) {
        throw new BadRequestException(
          `Waypoint at index ${index} must have a non-empty name.`,
        );
      }
      if (seenIds.has(wp.id)) {
        throw new BadRequestException(
          `Duplicate waypoint id "${wp.id}" is not allowed.`,
        );
      }
      seenIds.add(wp.id);

      this.validateCoordinate(wp, `waypoints[${index}]`);

      if (
        this.areSameCoordinates(wp, payload.origin) ||
        this.areSameCoordinates(wp, payload.destination)
      ) {
        throw new BadRequestException(
          `Waypoint "${wp.name}" cannot have the same coordinates as origin or destination.`,
        );
      }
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

  private areSameCoordinates(a: CoordinatePoint, b: CoordinatePoint): boolean {
    const epsilon = 1e-6;
    return Math.abs(a.lat - b.lat) < epsilon && Math.abs(a.lng - b.lng) < epsilon;
  }
}
