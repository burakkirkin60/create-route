/// <reference types="node" />

import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import {
  isValidWikidataId,
  buildWikidataUrl,
  parseWikidataResponse,
} from './places-wikidata.js';

const ID = 'Q206225';

function createImage(
  value: string,
  rank = 'normal',
) {
  return {
    rank,
    mainsnak: {
      snaktype: 'value',
      datavalue: {
        value,
        type: 'string',
      },
    },
  };
}

function createResponse(
  overrides: Record<string, unknown> = {},
) {
  return {
    entities: {
      [ID]: {
        id: ID,

        sitelinks: {
          trwiki: {
            title: 'Ankara Kalesi',
          },
          enwiki: {
            title: 'Ankara Castle',
          },
        },

        claims: {
          P18: [
            createImage('Ankara Castle.jpg'),
          ],
        },

        ...overrides,
      },
    },
  };
}

test('Accepts valid Wikidata IDs', () => {
  assert.equal(isValidWikidataId(ID), true);
  assert.equal(isValidWikidataId('Q1'), true);
});

test('Rejects invalid Wikidata IDs', () => {
  for (const id of [
    null,
    '',
    'Q0',
    'Q-1',
    'Q12|Q34',
    'P18',
    'Ankara',
  ]) {
    assert.equal(isValidWikidataId(id), false);
    assert.equal(buildWikidataUrl(id), null);
  }
});

test('Builds correct Wikidata API URL', () => {
  const url = buildWikidataUrl(ID);

  assert.ok(url);

  assert.equal(
    url.origin,
    'https://www.wikidata.org',
  );

  assert.equal(
    url.searchParams.get('action'),
    'wbgetentities',
  );

  assert.equal(
    url.searchParams.get('ids'),
    ID,
  );

  assert.equal(
    url.searchParams.get('sitefilter'),
    'trwiki|enwiki',
  );
});

test('Parses Wikipedia links and image file', () => {
  const result = parseWikidataResponse(
    createResponse(),
    ID,
  );

  assert.deepEqual(result, {
    id: ID,
    turkishWikipedia: 'tr:Ankara Kalesi',
    englishWikipedia: 'en:Ankara Castle',
    imageFileName: 'Ankara Castle.jpg',
  });
});

test('Handles missing Turkish Wikipedia articles', () => {
  const result = parseWikidataResponse(
    createResponse({
      sitelinks: {
        enwiki: {
          title: 'Ankara Castle',
        },
      },
    }),
    ID,
  );

  assert.ok(result);
  assert.equal(result.turkishWikipedia, null);

  assert.equal(
    result.englishWikipedia,
    'en:Ankara Castle',
  );
});

test('Prefers preferred-rank images', () => {
  const result = parseWikidataResponse(
    createResponse({
      claims: {
        P18: [
          createImage('Normal.jpg'),
          createImage('Preferred.jpg', 'preferred'),
        ],
      },
    }),
    ID,
  );

  assert.ok(result);

  assert.equal(
    result.imageFileName,
    'Preferred.jpg',
  );
});

test('Ignores deprecated images', () => {
  const result = parseWikidataResponse(
    createResponse({
      claims: {
        P18: [
          createImage('Old.jpg', 'deprecated'),
        ],
      },
    }),
    ID,
  );

  assert.ok(result);
  assert.equal(result.imageFileName, null);
});

test('Handles missing optional Wikidata data', () => {
  const result = parseWikidataResponse(
    createResponse({
      sitelinks: {},
      claims: {},
    }),
    ID,
  );

  assert.deepEqual(result, {
    id: ID,
    turkishWikipedia: null,
    englishWikipedia: null,
    imageFileName: null,
  });
});

test('Rejects missing and malformed entities', () => {
  for (const response of [
    null,
    {},
    { entities: {} },
    createResponse({ missing: '' }),
    createResponse({ id: 'Q999' }),
  ]) {
    assert.equal(
      parseWikidataResponse(response, ID),
      null,
    );
  }
});
