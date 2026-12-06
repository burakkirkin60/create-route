/// <reference types="node" />

import 'reflect-metadata';

import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import {
  BadGatewayException,
  BadRequestException,
  ServiceUnavailableException,
} from '@nestjs/common';

import { ConfigService } from '@nestjs/config';

import { PlacesService } from './places.service.js';
import type { PlacesRequestBudgetRepository } from './places-request-budget.repository.js';
import { PlacesRouteService } from './places-route.service.js';

import type {
  GeoapifyPlacesResponse,
  PlacesSearchRequest,
  RoutePlacesSearchRequest,
} from './places.types.js';

const validRequest: RoutePlacesSearchRequest = {
  geometry: {
    type: 'LineString',
    coordinates: [
      [0, 0],
      [0.1, 0],
    ],
  },
  radiusMeters: 5000,
};

function createServices() {
  const placesService = new PlacesService(
    new ConfigService({
      GEOAPIFY_API_KEY: 'test-api-key',
    }),
    {
      tryConsume: async () => true,
    } as unknown as PlacesRequestBudgetRepository,
  );

  const routeService = new PlacesRouteService(
    placesService,
  );

  return {
    placesService,
    routeService,
  };
}

function createFeature(
  id: string,
  name: string,
  longitude: number,
  latitude: number,
) {
  return {
    type: 'Feature',
    properties: {
      place_id: id,
      name,
      lon: longitude,
      lat: latitude,
      categories: [
        'tourism.sights',
        'tourism.sights.castle',
      ],
      historic: {
        type: 'castle',
      },
    },
  };
}

function createResponse(
  features: unknown[],
): GeoapifyPlacesResponse {
  return {
    type: 'FeatureCollection',
    features,
  };
}

test('Filters distant places and removes duplicates', async (t) => {
  const { placesService, routeService } =
    createServices();

  const first = createFeature(
    'place-1',
    'First Castle',
    0.02,
    0.01,
  );

  const second = createFeature(
    'place-2',
    'Second Castle',
    0.08,
    0.01,
  );

  const distant = createFeature(
    'place-3',
    'Distant Castle',
    0.05,
    0.1,
  );

  t.mock.method(
    placesService,
    'searchNearby',
    async () => createResponse([
      second,
      first,
      first,
      distant,
    ]),
  );

  const result =
    await routeService.searchAlongRoute(validRequest);

  assert.equal(result.places.length, 2);

  assert.deepEqual(
    result.places.map(place => place.id),
    ['place-1', 'place-2'],
  );

  for (const place of result.places) {
    assert.ok(
      place.distanceFromRouteMeters <= 5000,
    );
  }

  assert.equal(result.coverageComplete, true);
});

test('Searches route start midpoint and destination', async (t) => {
  const { placesService, routeService } =
    createServices();

  const requests: PlacesSearchRequest[] = [];

  const searchMock = t.mock.method(
    placesService,
    'searchNearby',
    async (payload: PlacesSearchRequest) => {
      requests.push(payload);

      return createResponse([]);
    },
  );

  const result =
    await routeService.searchAlongRoute(validRequest);

  assert.equal(searchMock.mock.callCount(), 3);

  assert.equal(requests[0].longitude, 0);

  assert.ok(
    Math.abs(requests[1].longitude - 0.05) < 0.000001,
  );

  assert.equal(requests[2].longitude, 0.1);

  for (const request of requests) {
    assert.ok(request.radiusMeters > 5000);
    assert.ok(request.radiusMeters <= 50000);
  }

  assert.equal(result.searchedPointCount, 3);
  assert.equal(result.successfulSearchCount, 3);
  assert.equal(result.failedSearchCount, 0);
});

test('Returns an empty list when no places are found', async (t) => {
  const { placesService, routeService } =
    createServices();

  t.mock.method(
    placesService,
    'searchNearby',
    async () => createResponse([]),
  );

  const result =
    await routeService.searchAlongRoute(validRequest);

  assert.deepEqual(result.places, []);
  assert.equal(result.coverageComplete, true);
  assert.equal(result.failedSearchCount, 0);
});

test('Preserves successful results during partial failures', async (t) => {
  const { placesService, routeService } =
    createServices();

  let calls = 0;

  t.mock.method(
    placesService,
    'searchNearby',
    async () => {
      calls++;

      if (calls === 1) {
        throw new BadGatewayException(
          'Provider failure',
        );
      }

      return createResponse([
        createFeature(
          'place-1',
          'Castle',
          0.05,
          0.01,
        ),
      ]);
    },
  );

  const result =
    await routeService.searchAlongRoute(validRequest);

  assert.equal(result.places.length, 1);
  assert.equal(result.successfulSearchCount, 2);
  assert.equal(result.failedSearchCount, 1);
  assert.equal(result.coverageComplete, false);
});

test('Throws an error when every search fails', async (t) => {
  const { placesService, routeService } =
    createServices();

  t.mock.method(
    placesService,
    'searchNearby',
    async () => {
      throw new BadGatewayException(
        'Provider failure',
      );
    },
  );

  await assert.rejects(
    () => routeService.searchAlongRoute(validRequest),
    BadGatewayException,
  );
});

test('Stops further batches when the provider is unavailable', async (t) => {
  const { placesService, routeService } =
    createServices();

  const searchMock = t.mock.method(
    placesService,
    'searchNearby',
    async () => {
      throw new ServiceUnavailableException(
        'Provider rate limit reached',
      );
    },
  );

  const longRoute: RoutePlacesSearchRequest = {
    geometry: {
      type: 'LineString',
      coordinates: [
        [0, 0],
        [1, 0],
      ],
    },
    radiusMeters: 5000,
  };

  await assert.rejects(
    () => routeService.searchAlongRoute(longRoute),
    ServiceUnavailableException,
  );

  assert.equal(searchMock.mock.callCount(), 4);
});

test('Reports incomplete coverage when result limit is reached', async (t) => {
  const { placesService, routeService } =
    createServices();

  const features = Array.from(
    { length: 20 },
    (_, index) => createFeature(
      `place-${index}`,
      `Castle ${index}`,
      0.05,
      0.01,
    ),
  );

  t.mock.method(
    placesService,
    'searchNearby',
    async () => createResponse(features),
  );

  const result =
    await routeService.searchAlongRoute(validRequest);

  assert.equal(result.places.length, 20);
  assert.equal(result.coverageComplete, false);
});

test('Rejects invalid routes before searching the provider', async (t) => {
  const { placesService, routeService } =
    createServices();

  const searchMock = t.mock.method(
    placesService,
    'searchNearby',
    async () => createResponse([]),
  );

  await assert.rejects(
    () => routeService.searchAlongRoute({
      geometry: {
        type: 'LineString',
        coordinates: [],
      },
    }),
    BadRequestException,
  );

  assert.equal(searchMock.mock.callCount(), 0);
});
