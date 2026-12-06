/// <reference types="node" />

import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import {
    readPlaceCategoryFilter,
    filterPlacesByCategory,
} from './places-filter.js';

const places = [
    { name: 'Ankara Kalesi', category: 'historical' },
    { name: 'Kaputaş Plajı', category: 'touristic' },
    { name: 'Aspendos', category: 'historical' },
];

test('Uses all categories by default', () => {
    assert.equal(readPlaceCategoryFilter({}), 'all');
});

test('Accepts valid category filters', () => {
    for (const category of ['all', 'historical', 'touristic']) {
        assert.equal(
            readPlaceCategoryFilter({ category }),
            category,
        );
    }
});

test('Rejects invalid category filters', () => {
    for (const category of ['restaurant', '', 123, null, []]) {
        assert.throws(() =>
            readPlaceCategoryFilter({ category }),
        );
    }
});

test('Returns all places without filtering', () => {
    assert.deepEqual(
        filterPlacesByCategory(places, 'all'),
        places,
    );
});

test('Filters historical places', () => {
    assert.deepEqual(
        filterPlacesByCategory(places, 'historical'),
        [places[0], places[2]],
    );
});

test('Filters touristic places', () => {
    assert.deepEqual(
        filterPlacesByCategory(places, 'touristic'),
        [places[1]],
    );
});

test('Handles empty place lists', () => {
    assert.deepEqual(
        filterPlacesByCategory([], 'historical'),
        [],
    );
});
