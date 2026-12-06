/// <reference types="node" />

import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import {
  buildWikipediaGeoSearchUrl,
  findWikipediaReference,
} from './places-wikipedia-search.js';

function createPage(
  overrides: Record<string, unknown> = {},
) {
  return {
    pageid: 123,
    ns: 0,
    title: 'Ankara Kalesi',
    lat: 39.9415,
    lon: 32.8654,
    dist: 50,
    ...overrides,
  };
}

function createResponse(
  pages: unknown[] = [createPage()],
) {
  return {
    query: {
      geosearch: pages,
    },
  };
}

test('Builds correct Wikipedia geographic search URL', () => {
  const url = buildWikipediaGeoSearchUrl(
    39.9415,
    32.8654,
  );

  assert.ok(url);

  assert.equal(
    url.origin,
    'https://tr.wikipedia.org',
  );

  assert.equal(
    url.searchParams.get('list'),
    'geosearch',
  );

  assert.equal(
    url.searchParams.get('gscoord'),
    '39.9415|32.8654',
  );

  assert.equal(
    url.searchParams.get('gsradius'),
    '500',
  );

  assert.equal(
    url.searchParams.get('gslimit'),
    '20',
  );
});

test('Rejects invalid geographic coordinates', () => {
  for (const [lat, lon] of [
    [91, 32],
    [-91, 32],
    [39, 181],
    [39, -181],
    [NaN, 32],
    [39, Infinity],
    ['39', 32],
    [null, 32],
  ]) {
    assert.equal(
      buildWikipediaGeoSearchUrl(lat, lon),
      null,
    );
  }
});

test('Finds a matching nearby Wikipedia article', () => {
  assert.equal(
    findWikipediaReference(
      createResponse(),
      'Ankara Kalesi',
    ),
    'tr:Ankara Kalesi',
  );
});

test('Handles Turkish uppercase letters', () => {
  assert.equal(
    findWikipediaReference(
      createResponse(),
      'ANKARA KALESİ',
    ),
    'tr:Ankara Kalesi',
  );
});

test('Rejects nearby places with different names', () => {
  assert.equal(
    findWikipediaReference(
      createResponse(),
      'Ankara Müzesi',
    ),
    null,
  );
});

test('Rejects distant Wikipedia articles', () => {
  assert.equal(
    findWikipediaReference(
      createResponse([
        createPage({ dist: 501 }),
      ]),
      'Ankara Kalesi',
    ),
    null,
  );
});

test('Rejects ambiguous matching articles', () => {
  assert.equal(
    findWikipediaReference(
      createResponse([
        createPage(),
        createPage({
          pageid: 456,
          title: 'Ankara-Kalesi',
        }),
      ]),
      'Ankara Kalesi',
    ),
    null,
  );
});

test('Rejects invalid namespaces and distances', () => {
  const pages = [
    createPage({ ns: 6 }),
    createPage({ dist: -1 }),
    createPage({ dist: NaN }),
    createPage({ dist: '50' }),
  ];

  assert.equal(
    findWikipediaReference(
      createResponse(pages),
      'Ankara Kalesi',
    ),
    null,
  );
});

test('Handles empty and malformed search results', () => {
  for (const response of [
    null,
    {},
    [],
    { query: null },
    createResponse([]),
    createResponse([null, {}, 123]),
  ]) {
    assert.equal(
      findWikipediaReference(
        response,
        'Ankara Kalesi',
      ),
      null,
    );
  }
});
