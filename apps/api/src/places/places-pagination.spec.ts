/// <reference types="node" />

import 'reflect-metadata';

import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import {
    BadGatewayException,
    ServiceUnavailableException,
} from '@nestjs/common';

import { ConfigService } from '@nestjs/config';
import { PlacesService } from './places.service.js';
import type { PlacesRequestBudgetRepository } from './places-request-budget.repository.js';
import { searchNearbyPages } from './places-pagination.js';

import type {
    GeoapifyPlacesResponse,
    PlacesSearchRequest,
} from './places.types.js';

const request: PlacesSearchRequest = {
    latitude: 39.9334,
    longitude: 32.8597,
    radiusMeters: 10000,
};

function createService(): PlacesService {
    return new PlacesService(
        new ConfigService({
            GEOAPIFY_API_KEY: 'test-api-key',
        }),
        {
            tryConsume: async () => true,
        } as unknown as PlacesRequestBudgetRepository,
    );
}

function createResponse(
    count: number,
    offset = 0,
): GeoapifyPlacesResponse {
    return {
        type: 'FeatureCollection',
        features: Array.from(
            { length: count },
            (_, index) => ({
                properties: {
                    place_id: `place-${offset + index}`,
                },
            }),
        ),
    };
}

test('Stops when the first page is incomplete', async (t) => {
    const service = createService();

    const mock = t.mock.method(
        service,
        'searchNearby',
        async () => createResponse(10),
    );

    const result = await searchNearbyPages(
        service,
        request,
    );

    assert.equal(result.features.length, 10);
    assert.equal(result.coverageComplete, true);
    assert.equal(mock.mock.callCount(), 1);
});

test('Loads additional pages with correct offsets', async (t) => {
    const service = createService();
    const offsets: number[] = [];

    t.mock.method(
        service,
        'searchNearby',
        async (
            payload: PlacesSearchRequest,
            offset = 0,
        ) => {
            offsets.push(offset);

            return createResponse(
                offset === 0 ? 20 : 5,
                offset,
            );
        },
    );

    const result = await searchNearbyPages(
        service,
        request,
    );

    assert.deepEqual(offsets, [0, 20]);
    assert.equal(result.features.length, 25);
    assert.equal(result.coverageComplete, true);
});

test('Stops after eight full pages', async (t) => {
    const service = createService();
    const offsets: number[] = [];

    t.mock.method(
        service,
        'searchNearby',
        async (
            payload: PlacesSearchRequest,
            offset = 0,
        ) => {
            offsets.push(offset);
            return createResponse(20, offset);
        },
    );

    const result = await searchNearbyPages(
        service,
        request,
    );

    assert.deepEqual(
        offsets,
        [0, 20, 40, 60, 80, 100, 120, 140],
    );

    assert.equal(result.features.length, 160);
    assert.equal(result.coverageComplete, false);
    assert.equal(result.pageRequestCount, 8);
    assert.equal(result.failedPageCount, 0);
    assert.equal(result.pageLimitReached, true);
});

test('Preserves results when a later page fails', async (t) => {
    const service = createService();

    t.mock.method(
        service,
        'searchNearby',
        async (
            payload: PlacesSearchRequest,
            offset = 0,
        ) => {
            if (offset > 0) {
                throw new BadGatewayException(
                    'Provider failure',
                );
            }

            return createResponse(20);
        },
    );

    const result = await searchNearbyPages(
        service,
        request,
    );

    assert.equal(result.features.length, 20);
    assert.equal(result.coverageComplete, false);
    assert.equal(result.stopSearching, false);
});

test('Stops searching when the provider is unavailable', async (t) => {
    const service = createService();

    t.mock.method(
        service,
        'searchNearby',
        async (
            payload: PlacesSearchRequest,
            offset = 0,
        ) => {
            if (offset > 0) {
                throw new ServiceUnavailableException(
                    'Rate limit reached',
                );
            }

            return createResponse(20);
        },
    );

    const result = await searchNearbyPages(
        service,
        request,
    );

    assert.equal(result.features.length, 20);
    assert.equal(result.coverageComplete, false);
    assert.equal(result.stopSearching, true);
});

test('Propagates first page failures', async (t) => {
    const service = createService();

    t.mock.method(
        service,
        'searchNearby',
        async () => {
            throw new BadGatewayException(
                'Provider failure',
            );
        },
    );

    await assert.rejects(
        () => searchNearbyPages(service, request),
        BadGatewayException,
    );
});

test('Sends the correct offset to Geoapify', async (t) => {
    const service = createService();

    t.mock.method(
        globalThis,
        'fetch',
        async (input: Parameters<typeof fetch>[0]) => {
            const url = new URL(String(input));

            assert.equal(
                url.searchParams.get('offset'),
                '20',
            );

            return Response.json(createResponse(5));
        },
    );

    await service.searchNearby(request, 20);
});
