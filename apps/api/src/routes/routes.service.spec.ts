/// <reference types="node" />

import 'reflect-metadata';
import { strict as assert } from 'node:assert';
import { afterEach, describe, it } from 'node:test';
import {
  BadRequestException,
  GatewayTimeoutException,
  HttpException,
  ServiceUnavailableException,
  UnprocessableEntityException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { RoutesService } from './routes.service.js';

describe('RoutesService (SCRUM-40, SCRUM-45, SCRUM-47)', () => {
  const antalya = { lat: 36.8969, lng: 30.7133 };
  const pamukkale = {
    id: 'place_pamukkale',
    name: 'Pamukkale Travertenleri',
    lat: 37.9204,
    lng: 29.1211,
  };
  const ankara = { lat: 39.9334, lng: 32.8597 };
  const originalFetch = globalThis.fetch;

  function createService(token = 'pk.test_token'): RoutesService {
    const configService = {
      get: (key: string) =>
        key === 'MAPBOX_ACCESS_TOKEN' ? token : undefined,
    } as unknown as ConfigService;
    return new RoutesService(configService);
  }

  afterEach(() => {
    globalThis.fetch = originalFetch;
  });

  it('orders coordinates as Origin -> Waypoint -> Destination in Mapbox URL', () => {
    const service = createService();
    const url = service.buildMapboxDirectionsUrl(
      antalya,
      ankara,
      [pamukkale],
      'pk.test_token',
    );

    assert.equal(
      url.pathname,
      `/directions/v5/mapbox/driving/${antalya.lng},${antalya.lat};${pamukkale.lng},${pamukkale.lat};${ankara.lng},${ankara.lat}`,
    );
    assert.equal(url.searchParams.get('geometries'), 'geojson');
    assert.equal(url.searchParams.get('overview'), 'full');
  });

  it('calculates Antalya -> Pamukkale -> Ankara route and echoes waypoints', async () => {
    const service = createService();
    let callCount = 0;
    globalThis.fetch = (async () => {
      callCount += 1;
      return {
        ok: true,
        status: 200,
        json: async () => ({
          code: 'Ok',
          routes: [
            {
              distance: 684200,
              duration: 28440,
              geometry: {
                type: 'LineString',
                coordinates: [
                  [30.7133, 36.8969],
                  [29.1211, 37.9204],
                  [32.8597, 39.9334],
                ],
              },
            },
          ],
        }),
      } as Response;
    }) as typeof fetch;

    const result = await service.calculateRoute({
      origin: antalya,
      destination: ankara,
      waypoints: [pamukkale],
    });

    assert.equal(callCount, 1);
    assert.equal(result.distanceMeters, 684200);
    assert.equal(result.durationSeconds, 28440);
    assert.deepEqual(result.waypoints, [pamukkale]);
    assert.equal(result.geometry.coordinates.length, 3);
  });

  it('rejects invalid waypoint coordinates before calling Mapbox', async () => {
    const service = createService();
    let callCount = 0;
    globalThis.fetch = (async () => {
      callCount += 1;
      throw new Error('fetch should not be called');
    }) as typeof fetch;

    await assert.rejects(
      () =>
        service.calculateRoute({
          origin: antalya,
          destination: ankara,
          waypoints: [{ ...pamukkale, lat: 120 }],
        }),
      BadRequestException,
    );

    assert.equal(callCount, 0);
  });

  it('rejects more than 1 waypoint in v1', async () => {
    const service = createService();
    let callCount = 0;
    globalThis.fetch = (async () => {
      callCount += 1;
      throw new Error('fetch should not be called');
    }) as typeof fetch;

    await assert.rejects(
      () =>
        service.calculateRoute({
          origin: antalya,
          destination: ankara,
          waypoints: [
            pamukkale,
            { id: 'place_2', name: 'Kaputaş Plajı', lat: 36.2289, lng: 29.4489 },
          ],
        }),
      BadRequestException,
    );

    assert.equal(callCount, 0);
  });

  it('maps Mapbox NoRoute responses to UnprocessableEntityException', async () => {
    const service = createService();
    globalThis.fetch = (async () =>
      ({
        ok: true,
        status: 200,
        json: async () => ({
          code: 'NoRoute',
          message: 'No route found',
        }),
      }) as Response) as typeof fetch;

    await assert.rejects(
      () =>
        service.calculateRoute({
          origin: antalya,
          destination: ankara,
          waypoints: [pamukkale],
        }),
      UnprocessableEntityException,
    );
  });

  it('maps Mapbox 401/429 and timeout errors to appropriate HTTP exceptions', async () => {
    const service = createService();

    globalThis.fetch = (async () =>
      ({ ok: false, status: 401 }) as Response) as typeof fetch;
    await assert.rejects(
      () => service.calculateRoute({ origin: antalya, destination: ankara }),
      ServiceUnavailableException,
    );

    globalThis.fetch = (async () =>
      ({ ok: false, status: 429 }) as Response) as typeof fetch;
    await assert.rejects(
      () => service.calculateRoute({ origin: antalya, destination: ankara }),
      HttpException,
    );

    const timeoutError = new Error('The operation was aborted due to timeout');
    timeoutError.name = 'TimeoutError';
    globalThis.fetch = (async () => {
      throw timeoutError;
    }) as typeof fetch;
    await assert.rejects(
      () => service.calculateRoute({ origin: antalya, destination: ankara }),
      GatewayTimeoutException,
    );
  });
});
