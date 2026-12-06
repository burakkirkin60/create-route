/// <reference types="node" />

import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import {
  parseWikipediaReference,
  buildWikipediaUrl,
  parseWikipediaResponse,
} from './places-wikipedia.js';

function createPage(
  overrides: Record<string, unknown> = {},
) {
  return {
    title: 'Ankara Kalesi',
    fullurl: 'https://tr.wikipedia.org/wiki/Ankara_Kalesi',
    extract: 'Ankara Kalesi tarihi bir yapıdır.',
    pageimage: 'Ankara_Castle.jpg',
    ...overrides,
  };
}

function createResponse(
  page = createPage(),
) {
  return {
    query: {
      rightsinfo: {
        text: 'Creative Commons Attribution-ShareAlike 4.0',
        url: 'https://creativecommons.org/licenses/by-sa/4.0/',
      },
      pages: [page],
    },
  };
}

test('Parses valid Wikipedia references', () => {
  assert.deepEqual(
    parseWikipediaReference('tr:Ankara Kalesi'),
    {
      language: 'tr',
      title: 'Ankara Kalesi',
    },
  );

  assert.deepEqual(
    parseWikipediaReference('en:Ankara Castle'),
    {
      language: 'en',
      title: 'Ankara Castle',
    },
  );
});

test('Rejects invalid Wikipedia references', () => {
  const references = [
    null,
    '',
    'Ankara Kalesi',
    'tr:',
    'invalid:Ankara',
    'tr.example.com:Ankara',
  ];

  for (const reference of references) {
    assert.equal(
      parseWikipediaReference(reference),
      null,
    );
  }
});

test('Builds correct Wikipedia API URL', () => {
  const url = buildWikipediaUrl('tr:Ankara Kalesi');

  assert.ok(url);

  assert.equal(
    url.origin,
    'https://tr.wikipedia.org',
  );

  assert.equal(url.pathname, '/w/api.php');

  assert.equal(
    url.searchParams.get('titles'),
    'Ankara Kalesi',
  );

  assert.equal(
    url.searchParams.get('action'),
    'query',
  );

  assert.equal(
    url.searchParams.get('pilicense'),
    'free',
  );

  assert.equal(
    url.searchParams.get('formatversion'),
    '2',
  );
});

test('Parses description and image reference', () => {
  const result = parseWikipediaResponse(
    createResponse(),
    'tr',
  );

  assert.ok(result);

  assert.equal(result.title, 'Ankara Kalesi');
  assert.equal(result.language, 'tr');

  assert.equal(
    result.description,
    'Ankara Kalesi tarihi bir yapıdır.',
  );

  assert.equal(
    result.imageFileName,
    'Ankara_Castle.jpg',
  );

  assert.equal(
    result.sourceUrl,
    'https://tr.wikipedia.org/wiki/Ankara_Kalesi',
  );

  assert.ok(result.license);
  assert.ok(result.licenseUrl);
});

test('Rejects missing or invalid Wikipedia pages', () => {
  assert.equal(
    parseWikipediaResponse(
      createResponse(createPage({ missing: true })),
      'tr',
    ),
    null,
  );

  assert.equal(
    parseWikipediaResponse(
      createResponse(createPage({ invalid: true })),
      'tr',
    ),
    null,
  );
});

test('Rejects disambiguation pages', () => {
  const response = createResponse(
    createPage({
      pageprops: {
        disambiguation: '',
      },
    }),
  );

  assert.equal(
    parseWikipediaResponse(response, 'tr'),
    null,
  );
});

test('Does not use descriptions without license information', () => {
  const response = {
    query: {
      pages: [createPage()],
    },
  };

  const result = parseWikipediaResponse(
    response,
    'tr',
  );

  assert.ok(result);
  assert.equal(result.description, null);
  assert.equal(result.license, null);
  assert.equal(result.licenseUrl, null);
});

test('Rejects invalid Wikipedia source URLs', () => {
  const invalidUrls = [
    'http://tr.wikipedia.org/wiki/Ankara',
    'https://example.com/wiki/Ankara',
    'not-a-url',
  ];

  for (const fullurl of invalidUrls) {
    const response = createResponse(
      createPage({ fullurl }),
    );

    assert.equal(
      parseWikipediaResponse(response, 'tr'),
      null,
    );
  }
});

test('Handles malformed Wikipedia responses', () => {
  const responses = [
    null,
    {},
    [],
    { query: null },
    { query: { pages: [] } },
    { query: { pages: null } },
  ];

  for (const response of responses) {
    assert.equal(
      parseWikipediaResponse(response, 'tr'),
      null,
    );
  }
});
