/// <reference types="node" />

import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import {
    RoutePlacesCache,
    buildRouteCacheKey,
} from './places-route-cache.js';

const route = {
    geometry: {
        type: 'LineString',
        coordinates: [
            [30.7133, 36.8969],
            [32.8597, 39.9334],
        ],
    },
    radiusMeters: 5000,
};

test('Returns cached route results', () => {
    const cache = new RoutePlacesCache<string>();

    cache.set('route1', 'result');

    assert.equal(cache.get('route1'), 'result');
});

test('Returns undefined for missing cache entries', () => {
    const cache = new RoutePlacesCache<string>();

    assert.equal(cache.get('unknown'), undefined);
});

test('Removes expired route results', () => {
    let now = 0;

    const cache = new RoutePlacesCache<string>(
        1000,
        20,
        () => now,
    );

    cache.set('route1', 'result');

    now = 1000;

    assert.equal(cache.get('route1'), undefined);
});

test('Removes oldest entries when capacity is reached', () => {
    const cache = new RoutePlacesCache<string>(
        300000,
        2,
    );

    cache.set('route1', 'first');
    cache.set('route2', 'second');
    cache.set('route3', 'third');

    assert.equal(cache.get('route1'), undefined);
    assert.equal(cache.get('route2'), 'second');
    assert.equal(cache.get('route3'), 'third');
});

test('Creates different keys for different search radiuses', () => {
    assert.notEqual(
        buildRouteCacheKey(route),
        buildRouteCacheKey({
            ...route,
            radiusMeters: 10000,
        }),
    );
});

test('Shares cached results between category filters', () => {
    assert.equal(
        buildRouteCacheKey({
            ...route,
            category: 'historical',
        }),
        buildRouteCacheKey({
            ...route,
            category: 'touristic',
        }),
    );
});

test('Protects cached data from external modifications', () => {
    const cache =
        new RoutePlacesCache<{ name: string }>();

    const original = { name: 'Ankara Kalesi' };

    cache.set('route1', original);

    original.name = 'Changed';

    const cached = cache.get('route1');

    assert.ok(cached);

    cached.name = 'Changed again';

    assert.equal(
        cache.get('route1')?.name,
        'Ankara Kalesi',
    );
});
