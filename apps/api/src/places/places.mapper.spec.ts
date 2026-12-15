/// <reference types="node" />

import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import { normalizePlaces } from './places.mapper.js';
import type {
  GeoapifyPlacesResponse,
} from './places.types.js';

function createFeature(
  overrides: Record<string, unknown> = {},
) {
  return {
    type: 'Feature',
    properties: {
      place_id: 'ankara-kalesi-id',
      name: 'Ankara Kalesi',
      lat: 39.9414931,
      lon: 32.865427,
      categories: [
        'tourism.sights',
        'tourism.sights.castle',
      ],
      formatted: 'Altındağ, Ankara, Türkiye',
      historic: {
        type: 'castle',
      },
      wiki_and_media: {
        wikipedia: 'tr:Ankara Kalesi',
        wikidata: 'Q206225',
      },
      datasource: {
        attribution: '© OpenStreetMap contributors',
        license: 'Open Database License',
      },
      ...overrides,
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

test('Normalizes valid place data', () => {
  const result = normalizePlaces(
    createResponse([createFeature()]),
  );

  assert.equal(result.length, 1);

  const place = result[0];

  assert.equal(place.id, 'ankara-kalesi-id');
  assert.equal(place.name, 'Ankara Kalesi');
  assert.equal(place.latitude, 39.9414931);
  assert.equal(place.longitude, 32.865427);
  assert.equal(place.category, 'historical');
  assert.equal(place.address, 'Altındağ, Ankara, Türkiye');
  assert.equal(place.wikipedia, 'tr:Ankara Kalesi');
  assert.equal(place.wikidata, 'Q206225');
  assert.equal(place.sourceLicense, 'Open Database License');
});

test('Handles missing optional fields', () => {
  const result = normalizePlaces(
    createResponse([
      createFeature({
        formatted: undefined,
        historic: undefined,
        wiki_and_media: undefined,
        datasource: undefined,
        categories: undefined,
      }),
    ]),
  );

  assert.equal(result.length, 1);

  const place = result[0];

  assert.equal(place.address, null);
  assert.equal(place.description, null);
  assert.equal(place.photoUrl, null);
  assert.equal(place.wikipedia, null);
  assert.equal(place.wikidata, null);
  assert.equal(place.wikimediaCommons, null);
  assert.equal(place.attribution, null);
  assert.equal(place.sourceLicense, null);
  assert.equal(place.sourceUrl, null);
  assert.equal(place.category, 'touristic');
  assert.deepEqual(place.categories, []);
});

test('Filters places without valid names or IDs', () => {
  const result = normalizePlaces(
    createResponse([
      createFeature({ name: undefined }),
      createFeature({ name: '   ' }),
      createFeature({ place_id: undefined }),
      createFeature({ place_id: '' }),
    ]),
  );

  assert.deepEqual(result, []);
});

test('Filters places with invalid coordinates', () => {
  const result = normalizePlaces(
    createResponse([
      createFeature({ lat: 100 }),
      createFeature({ lon: 200 }),
      createFeature({ lat: NaN }),
      createFeature({ lon: Infinity }),
      createFeature({ lat: '39.94' }),
      createFeature({ lon: undefined }),
    ]),
  );

  assert.deepEqual(result, []);
});

test('Removes duplicate places by ID', () => {
  const result = normalizePlaces(
    createResponse([
      createFeature(),
      createFeature(),
      createFeature(),
    ]),
  );

  assert.equal(result.length, 1);
});

test('Handles empty and malformed feature lists', () => {
  assert.deepEqual(
    normalizePlaces(createResponse([])),
    [],
  );

  assert.deepEqual(
    normalizePlaces(
      createResponse([
        null,
        undefined,
        123,
        'invalid',
        {},
        { properties: null },
        { properties: [] },
      ]),
    ),
    [],
  );
});
test('Classifies castles without historic metadata as historical', () => {
  const result = normalizePlaces(
    createResponse([
      createFeature({
        historic: undefined,
        categories: ['tourism.sights.castle'],
      }),
    ]),
  );

  assert.equal(result[0].category, 'historical');
});

test('Classifies archaeological sites as historical', () => {
  const result = normalizePlaces(
    createResponse([
      createFeature({
        historic: undefined,
        categories: ['tourism.sights.archaeological_site'],
      }),
    ]),
  );

  assert.equal(result[0].category, 'historical');
});

test('Classifies ordinary museums as touristic', () => {
  const result = normalizePlaces(
    createResponse([
      createFeature({
        historic: undefined,
        categories: ['entertainment.museum'],
      }),
    ]),
  );

  assert.equal(result[0].category, 'touristic');
});

test('Preserves explicit non-historical classification', () => {
  const result = normalizePlaces(
    createResponse([
      createFeature({
        historic: { type: 'no' },
        categories: ['tourism.sights.castle'],
      }),
    ]),
  );

  assert.equal(result[0].category, 'touristic');
});