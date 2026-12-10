/// <reference types="node" />

import 'reflect-metadata';
import { strict as assert } from 'node:assert';
import { test } from 'node:test';
import { HttpException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PlacesService } from './places.service.js';
import type { PlacesRequestBudgetRepository } from './places-request-budget.repository.js';
const validRequest = {
  latitude: 39.9334,
  longitude: 32.8597,
  radiusMeters: 10000,
};

function createService(
  apiKey = 'test-api-key',
  tryConsume: PlacesRequestBudgetRepository['tryConsume'] =
    async () => true,
) {
  const repository = {
    tryConsume,
  } as PlacesRequestBudgetRepository;

  return new PlacesService(
    new ConfigService({
      GEOAPIFY_API_KEY: apiKey,
    }),
    repository,
  );
}

function hasStatus(expectedStatus: number) {
  return (error: unknown): boolean => {
    assert.ok(error instanceof HttpException);
    assert.equal(error.getStatus(), expectedStatus);
    return true;
  };
}

test('Returns valid place data', async (t) => {
  const service = createService();

  const expected = {
    type: 'FeatureCollection',
    features: [
      {
        type: 'Feature',
        properties: {
          name: 'Ankara Kalesi',
          place_id: 'test-place-id',
        },
        geometry: {
          type: 'Point',
          coordinates: [32.865427, 39.9414931],
        },
      },
    ],
  };

  t.mock.method(globalThis, 'fetch', async () => {
    return Response.json(expected);
  });

  const result = await service.searchNearby(validRequest);

  assert.deepEqual(result, expected);
});

test('Builds correct API query parameters', async (t) => {
  const service = createService();

  t.mock.method(
    globalThis,
    'fetch',
    async (input: Parameters<typeof fetch>[0]) => {
      const url = new URL(String(input));

      assert.equal(
        url.origin,
        'https://api.geoapify.com',
      );

      assert.equal(url.pathname, '/v2/places');

      assert.equal(
        url.searchParams.get('categories')?.split(',').length,
        25,
      );

      assert.ok(
        url.searchParams.get('categories')
          ?.split(',')
          .includes('entertainment.museum'),
      );

      assert.equal(
        url.searchParams.get('filter'),
        'circle:32.8597,39.9334,10000',
      );

      assert.equal(url.searchParams.get('limit'), '20');
      assert.equal(url.searchParams.get('lang'), 'tr');
      assert.equal(
        url.searchParams.get('apiKey'),
        'test-api-key',
      );

      return Response.json({
        type: 'FeatureCollection',
        features: [],
      });
    },
  );

  await service.searchNearby(validRequest);
});

test('Accepts empty place results', async (t) => {
  const service = createService();

  t.mock.method(globalThis, 'fetch', async () => {
    return Response.json({
      type: 'FeatureCollection',
      features: [],
    });
  });

  const result = await service.searchNearby(validRequest);

  assert.deepEqual(result.features, []);
});

test('Rejects missing API key', async (t) => {
  const service = createService('');

  const fetchMock = t.mock.method(
    globalThis,
    'fetch',
    async () => Response.json({}),
  );

  await assert.rejects(
    () => service.searchNearby(validRequest),
    hasStatus(503),
  );

  assert.equal(fetchMock.mock.callCount(), 0);
});

const invalidRequests = [
  {
    name: 'Invalid latitude',
    payload: { ...validRequest, latitude: 100 },
  },
  {
    name: 'Invalid longitude',
    payload: { ...validRequest, longitude: 200 },
  },
  {
    name: 'Negative radius',
    payload: { ...validRequest, radiusMeters: -100 },
  },
  {
    name: 'Radius exceeds maximum',
    payload: { ...validRequest, radiusMeters: 50001 },
  },
  {
    name: 'Non-finite coordinate',
    payload: { ...validRequest, latitude: NaN },
  },
];

for (const scenario of invalidRequests) {
  test(scenario.name, async (t) => {
    const service = createService();

    const fetchMock = t.mock.method(
      globalThis,
      'fetch',
      async () => Response.json({}),
    );

    await assert.rejects(
      () => service.searchNearby(scenario.payload),
      hasStatus(400),
    );

    assert.equal(fetchMock.mock.callCount(), 0);
  });
}

test('Handles network connection failure', async (t) => {
  const service = createService();

  t.mock.method(globalThis, 'fetch', async () => {
    throw new TypeError('Network connection failed');
  });

  await assert.rejects(
    () => service.searchNearby(validRequest),
    hasStatus(502),
  );
});

test('Handles API request timeout', async (t) => {
  const service = createService();

  t.mock.method(
    AbortSignal,
    'timeout',
    () => AbortSignal.abort(),
  );

  t.mock.method(globalThis, 'fetch', async () => {
    throw new DOMException(
      'Request timed out',
      'TimeoutError',
    );
  });

  await assert.rejects(
    () => service.searchNearby(validRequest),
    hasStatus(504),
  );
});

const httpErrors = [
  { providerStatus: 401, expectedStatus: 502 },
  { providerStatus: 403, expectedStatus: 502 },
  { providerStatus: 429, expectedStatus: 503 },
  { providerStatus: 500, expectedStatus: 502 },
];

for (const scenario of httpErrors) {
  test(
    `Handles provider HTTP ${scenario.providerStatus}`,
    async (t) => {
      const service = createService();

      t.mock.method(globalThis, 'fetch', async () => {
        return new Response(null, {
          status: scenario.providerStatus,
        });
      });

      await assert.rejects(
        () => service.searchNearby(validRequest),
        hasStatus(scenario.expectedStatus),
      );
    },
  );
}

test('Rejects invalid JSON response', async (t) => {
  const service = createService();

  t.mock.method(globalThis, 'fetch', async () => {
    return new Response('{invalid-json', {
      status: 200,
    });
  });

  await assert.rejects(
    () => service.searchNearby(validRequest),
    hasStatus(502),
  );
});

test('Rejects HTML response with HTTP 200', async (t) => {
  const service = createService();

  t.mock.method(globalThis, 'fetch', async () => {
    return new Response(
      '<html>Server error</html>',
      {
        status: 200,
        headers: {
          'Content-Type': 'text/html',
        },
      },
    );
  });

  await assert.rejects(
    () => service.searchNearby(validRequest),
    hasStatus(502),
  );
});

test('Rejects unexpected JSON structure', async (t) => {
  const service = createService();

  t.mock.method(globalThis, 'fetch', async () => {
    return Response.json({
      type: 'FeatureCollection',
      features: null,
    });
  });

  await assert.rejects(
    () => service.searchNearby(validRequest),
    hasStatus(502),
  );
});


test('Merges simultaneous identical requests', async (t) => {
  const service = createService();

  const expected = {
    type: 'FeatureCollection',
    features: [],
  };

  const fetchMock = t.mock.method(
    globalThis,
    'fetch',
    async () => Response.json(expected),
  );

  const results = await Promise.all([
    service.searchNearby(validRequest),
    service.searchNearby(validRequest),
    service.searchNearby(validRequest),
  ]);

  assert.equal(fetchMock.mock.callCount(), 1);

  for (const result of results) {
    assert.deepEqual(result, expected);
  }
});

test('Limits provider request frequency', async (t) => {
  const service = createService();
  const requestTimes: number[] = [];

  const fetchMock = t.mock.method(
    globalThis,
    'fetch',
    async () => {
      requestTimes.push(performance.now());

      return Response.json({
        type: 'FeatureCollection',
        features: [],
      });
    },
  );

  await Promise.all([
    service.searchNearby(validRequest),
    service.searchNearby({
      ...validRequest,
      latitude: 36.8969,
      longitude: 30.7133,
    }),
    service.searchNearby({
      ...validRequest,
      latitude: 37.8714,
      longitude: 32.4846,
    }),
  ]);

  assert.equal(fetchMock.mock.callCount(), 3);

  for (let i = 1; i < requestTimes.length; i++) {
    const interval =
      requestTimes[i] - requestTimes[i - 1];

    assert.ok(
      interval >= 245,
      `Request interval is too short: ${interval} ms`,
    );
  }
});

test('Clears completed requests from in-flight map', async (t) => {
  const service = createService();

  const fetchMock = t.mock.method(
    globalThis,
    'fetch',
    async () => Response.json({
      type: 'FeatureCollection',
      features: [],
    }),
  );

  await service.searchNearby(validRequest);
  await service.searchNearby(validRequest);

  assert.equal(fetchMock.mock.callCount(), 2);
});

test('Clears failed requests and allows retry', async (t) => {
  const service = createService();

  let attempts = 0;

  const fetchMock = t.mock.method(
    globalThis,
    'fetch',
    async () => {
      attempts++;

      if (attempts === 1) {
        throw new TypeError('Network failure');
      }

      return Response.json({
        type: 'FeatureCollection',
        features: [],
      });
    },
  );

  await assert.rejects(
    () => service.searchNearby(validRequest),
    hasStatus(502),
  );

  const result = await service.searchNearby(validRequest);

  assert.deepEqual(result.features, []);
  assert.equal(fetchMock.mock.callCount(), 2);
});

test('Rejects requests when the queue is full', async (t) => {
  const service = createService();

  const fetchMock = t.mock.method(
    globalThis,
    'fetch',
    async () => Response.json({
      type: 'FeatureCollection',
      features: [],
    }),
  );

  const requests = Array.from(
    { length: 9 },
    (_, index) =>
      service.searchNearby({
        ...validRequest,
        latitude: 39 + index * 0.01,
      }),
  );

  const results = await Promise.allSettled(requests);

  const successful = results.filter(
    result => result.status === 'fulfilled',
  );

  const failed = results.filter(
    result => result.status === 'rejected',
  );

  assert.equal(successful.length, 8);
  assert.equal(failed.length, 1);
  assert.equal(fetchMock.mock.callCount(), 8);

  const rejected = failed[0];

  assert.ok(rejected.status === 'rejected');
  assert.ok(rejected.reason instanceof HttpException);
  assert.equal(rejected.reason.getStatus(), 503);
});


test('Blocks provider requests when daily budget is exhausted', async (t) => {
  const { PlacesRequestBudget } =
    await import('./places-request-budget.js');

  const service = createService();

  t.mock.method(
    PlacesRequestBudget.prototype,
    'tryConsume',
    async () => false,
  );

  const fetchMock = t.mock.method(
    globalThis,
    'fetch',
    async () => Response.json({
      type: 'FeatureCollection',
      features: [],
    }),
  );

  await assert.rejects(
    () => service.searchNearby(validRequest),
    hasStatus(503),
  );

  assert.equal(fetchMock.mock.callCount(), 0);
});

test('Consumes budget only once for identical concurrent requests', async (t) => {
  const { PlacesRequestBudget } =
    await import('./places-request-budget.js');

  const service = createService();

  const budgetMock = t.mock.method(
    PlacesRequestBudget.prototype,
    'tryConsume',
    async () => true,
  );

  const fetchMock = t.mock.method(
    globalThis,
    'fetch',
    async () => Response.json({
      type: 'FeatureCollection',
      features: [],
    }),
  );

  await Promise.all([
    service.searchNearby(validRequest),
    service.searchNearby(validRequest),
    service.searchNearby(validRequest),
  ]);

  assert.equal(budgetMock.mock.callCount(), 1);
  assert.equal(fetchMock.mock.callCount(), 1);
});

test('Does not consume budget for invalid requests', async (t) => {
  const { PlacesRequestBudget } =
    await import('./places-request-budget.js');

  const service = createService();

  const budgetMock = t.mock.method(
    PlacesRequestBudget.prototype,
    'tryConsume',
    async () => true,
  );

  const fetchMock = t.mock.method(
    globalThis,
    'fetch',
    async () => Response.json({}),
  );

  await assert.rejects(
    () => service.searchNearby({
      ...validRequest,
      latitude: 100,
    }),
    hasStatus(400),
  );

  assert.equal(budgetMock.mock.callCount(), 0);
  assert.equal(fetchMock.mock.callCount(), 0);
});



test('Returns normalized places through the service', async (t) => {
  const service = createService();

  const feature = {
    type: 'Feature',
    properties: {
      place_id: 'ankara-kalesi-id',
      name: 'Ankara Kalesi',
      lat: 39.9414931,
      lon: 32.865427,
      historic: {
        type: 'castle',
      },
    },
  };

  const fetchMock = t.mock.method(
    globalThis,
    'fetch',
    async () => Response.json({
      type: 'FeatureCollection',
      features: [
        feature,
        feature,
        { properties: {} },
      ],
    }),
  );

  const result =
    await service.searchNearbyNormalized(validRequest);

  assert.equal(result.length, 1);
  assert.equal(result[0].id, 'ankara-kalesi-id');
  assert.equal(result[0].name, 'Ankara Kalesi');
  assert.equal(result[0].category, 'historical');
  assert.equal(result[0].latitude, 39.9414931);
  assert.equal(result[0].longitude, 32.865427);
  assert.equal(fetchMock.mock.callCount(), 1);
});

test('Returns an empty normalized list when no places exist', async (t) => {
  const service = createService();

  t.mock.method(
    globalThis,
    'fetch',
    async () => Response.json({
      type: 'FeatureCollection',
      features: [],
    }),
  );

  const result =
    await service.searchNearbyNormalized(validRequest);

  assert.deepEqual(result, []);
});

test('Propagates provider errors during normalization', async (t) => {
  const service = createService();

  t.mock.method(
    globalThis,
    'fetch',
    async () => new Response(null, {
      status: 500,
    }),
  );

  await assert.rejects(
    () => service.searchNearbyNormalized(validRequest),
    hasStatus(502),
  );
});
test('Blocks provider requests when the budget database fails', async (t) => {
  const service = createService(
    'test-api-key',
    async () => {
      throw new Error('Database unavailable');
    },
  );

  const fetchMock = t.mock.method(
    globalThis,
    'fetch',
    async () => Response.json({
      type: 'FeatureCollection',
      features: [],
    }),
  );

  await assert.rejects(
    () => service.searchNearby(validRequest),
    hasStatus(503),
  );

  assert.equal(fetchMock.mock.callCount(), 0);
});
test('Removes duplicate nearby places with different provider IDs', async (t) => {
  const service = createService();

  const firstPlace = {
    properties: {
      place_id: 'mevlana-building',
      name: 'Mevlana Museum',
      lat: 37.8706776,
      lon: 32.5049646,
      categories: ['entertainment.museum'],
      wiki_and_media: {
        wikidata: 'Q902957',
      },
    },
  };

  const secondPlace = {
    properties: {
      ...firstPlace.properties,
      place_id: 'mevlana-point',
      lat: 37.870962,
      lon: 32.5057106,
    },
  };

  const differentPlace = {
    properties: {
      place_id: 'different-museum',
      name: 'Different Museum',
      lat: 37.871,
      lon: 32.506,
      categories: ['entertainment.museum'],
      wiki_and_media: {
        wikidata: 'Q123456',
      },
    },
  };

  t.mock.method(
    globalThis,
    'fetch',
    async () => Response.json({
      type: 'FeatureCollection',
      features: [
        firstPlace,
        secondPlace,
        differentPlace,
      ],
    }),
  );

  const result =
    await service.searchNearbyNormalized(validRequest);

  assert.equal(result.length, 2);

  assert.equal(
    result.filter(
      place => place.wikidata === 'Q902957',
    ).length,
    1,
  );

  assert.ok(
    result.some(
      place => place.id === 'different-museum',
    ),
  );
});

test('Retrieves Geoapify place details', async (t) => {
  const service = createService();

  const fetchMock = t.mock.method(
    globalThis,
    'fetch',
    async (input: string) => {
      const url = new URL(input);

      assert.equal(url.pathname, '/v2/place-details');
      assert.equal(url.searchParams.get('id'), 'test-place');
      assert.equal(url.searchParams.get('features'), 'details');

      return Response.json({
        type: 'FeatureCollection',
        features: [
          {
            properties: {
              feature_type: 'details',
              place_id: 'test-place',
              name: 'Test Museum',
              lat: 37.87,
              lon: 32.50,
              wiki_and_media: {
                wikidata: 'Q902957',
              },
            },
          },
        ],
      });
    },
  );

  const result = await service.getPlaceDetails('test-place');

  assert.ok(result);
  assert.equal(result.wikidata, 'Q902957');
  assert.equal(fetchMock.mock.callCount(), 1);
});

test('Rejects invalid Geoapify detail IDs', async (t) => {
  const service = createService();

  const fetchMock = t.mock.method(
    globalThis,
    'fetch',
    async () => Response.json({}),
  );

  await assert.rejects(
    () => service.getPlaceDetails('invalid|id'),
    hasStatus(400),
  );

  assert.equal(fetchMock.mock.callCount(), 0);
});

test('Applies daily budget to Geoapify detail requests', async (t) => {
  const service = createService(
    'test-api-key',
    async () => false,
  );

  const fetchMock = t.mock.method(
    globalThis,
    'fetch',
    async () => Response.json({}),
  );

  await assert.rejects(
    () => service.getPlaceDetails('test-place'),
    hasStatus(503),
  );

  assert.equal(fetchMock.mock.callCount(), 0);
});
