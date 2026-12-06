import { BadRequestException } from '@nestjs/common';

import {
  calculateRouteLengthMeters,
} from './places-route.utils.js';

import type {
  RouteCoordinate,
  RoutePlacesSearchRequest,
} from './places.types.js';

export function validateRoutePlacesRequest(
  payload: unknown,
): RoutePlacesSearchRequest & { radiusMeters: number } {
  if (
    !payload ||
    typeof payload !== 'object' ||
    Array.isArray(payload)
  ) {
    throw new BadRequestException(
      'Request body is required.',
    );
  }

  const data = payload as Record<string, unknown>;
  const geometry = data.geometry;

  if (
    !geometry ||
    typeof geometry !== 'object' ||
    Array.isArray(geometry)
  ) {
    throw new BadRequestException(
      'Route geometry is required.',
    );
  }

  const route = geometry as Record<string, unknown>;

  if (
    route.type !== 'LineString' ||
    !Array.isArray(route.coordinates) ||
    route.coordinates.length < 2
  ) {
    throw new BadRequestException(
      'Route must contain at least two coordinates.',
    );
  }

  if (route.coordinates.length > 50000) {
    throw new BadRequestException(
      'Route contains too many coordinates.',
    );
  }

  const coordinates: RouteCoordinate[] =
    route.coordinates.map((point): RouteCoordinate => {
      if (
        !Array.isArray(point) ||
        point.length !== 2 ||
        typeof point[0] !== 'number' ||
        typeof point[1] !== 'number' ||
        !Number.isFinite(point[0]) ||
        !Number.isFinite(point[1]) ||
        point[0] < -180 ||
        point[0] > 180 ||
        point[1] < -90 ||
        point[1] > 90
      ) {
        throw new BadRequestException(
          'Invalid route coordinate.',
        );
      }

      return [point[0], point[1]];
    });

  if (calculateRouteLengthMeters(coordinates) === 0) {
    throw new BadRequestException(
      'Route length must be greater than zero.',
    );
  }

  const radiusMeters =
    data.radiusMeters === undefined
      ? 5000
      : data.radiusMeters;

  if (
    typeof radiusMeters !== 'number' ||
    !Number.isInteger(radiusMeters) ||
    radiusMeters < 1000 ||
    radiusMeters > 20000
  ) {
    throw new BadRequestException(
      'Radius must be between 1000 and 20000 meters.',
    );
  }

  return {
    geometry: {
      type: 'LineString',
      coordinates,
    },
    radiusMeters,
  };
}
