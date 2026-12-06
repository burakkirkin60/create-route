/// <reference types="node" />

import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import {
  isLikelyRelevantPlace,
  deduplicateRoutePlaces,
} from './places-quality.js';

import type {
  RoutePlaceRecommendation,
} from './places.types.js';

function createPlace(
  overrides: Partial<RoutePlaceRecommendation> = {},
): RoutePlaceRecommendation {
  return {
    id: 'place-1',
    name: 'Ankara Kalesi',
    latitude: 39.9414931,
    longitude: 32.865427,
    category: 'historical',
    categories: ['tourism.sights.castle'],
    address: null,
    description: null,
    photoUrl: null,
    wikipedia: null,
    wikidata: null,
    wikimediaCommons: null,
    attribution: null,
    sourceLicense: null,
    sourceUrl: null,
    distanceFromRouteMeters: 100,
    distanceFromStartMeters: 1000,
    ...overrides,
  };
}

test('Accepts relevant historical places', () => {
  assert.equal(
    isLikelyRelevantPlace(createPlace()),
    true,
  );
});

test('Rejects hotels without references', () => {
  assert.equal(
    isLikelyRelevantPlace(
      createPlace({ name: 'Atam Hotel' }),
    ),
    false,
  );
});

test('Rejects shopping centers without references', () => {
  assert.equal(
    isLikelyRelevantPlace(
      createPlace({
        name: '11. Stock Einkaufszentrum',
      }),
    ),
    false,
  );
});

test('Rejects likely private houses', () => {
  assert.equal(
    isLikelyRelevantPlace(
      createPlace({ name: 'Hasan ev' }),
    ),
    false,
  );
});

test('Preserves referenced historical buildings', () => {
  assert.equal(
    isLikelyRelevantPlace(
      createPlace({
        name: 'Tarihi Otel',
        wikidata: 'Q123456',
      }),
    ),
    true,
  );
});

test('Removes duplicates with identical IDs', () => {
  const first = createPlace();
  const second = createPlace();

  assert.equal(
    deduplicateRoutePlaces([first, second]).length,
    1,
  );
});

test('Removes duplicates with identical Wikidata', () => {
  const first = createPlace({
    id: 'first',
    name: 'Kusura Höyük',
    wikidata: 'Q6099931',
  });

  const second = createPlace({
    id: 'second',
    name: 'Kusura Höyük',
    wikidata: 'Q6099931',
  });

  assert.equal(
    deduplicateRoutePlaces([first, second]).length,
    1,
  );
});

test('Removes duplicates with matching names and coordinates', () => {
  const first = createPlace({
    id: 'first',
    name: 'Ankara Kalesi',
  });

  const second = createPlace({
    id: 'second',
    name: 'ANKARA KALESİ',
  });

  assert.equal(
    deduplicateRoutePlaces([first, second]).length,
    1,
  );
});

test('Prefers duplicate with richer metadata', () => {
  const first = createPlace({
    id: 'first',
    name: 'Havacılık Müzesi',
    latitude: 39.9480434,
    longitude: 32.7042763,
    address: 'Fatih Sultan Mehmet Bulvarı',
  });

  const second = createPlace({
    id: 'second',
    name: 'Havacılık Müzesi',
    latitude: 39.9491839,
    longitude: 32.7021331,
    address: 'Fatih Sultan Mehmet Bulvarı',
    wikipedia: 'tr:Ankara Hava Kuvvetleri Müzesi',
    wikidata: 'Q28220945',
  });

  const result = deduplicateRoutePlaces([
    first,
    second,
  ]);

  assert.equal(result.length, 1);
  assert.equal(result[0].id, 'second');
});

test('Preserves different places with identical names', () => {
  const first = createPlace({
    id: 'first',
    name: 'Atatürk Müzesi',
    latitude: 39.93,
    longitude: 32.85,
  });

  const second = createPlace({
    id: 'second',
    name: 'Atatürk Müzesi',
    latitude: 36.89,
    longitude: 30.71,
  });

  assert.equal(
    deduplicateRoutePlaces([first, second]).length,
    2,
  );
});

test('Preserves places with different Wikidata IDs', () => {
  const first = createPlace({
    id: 'first',
    wikidata: 'Q100',
  });

  const second = createPlace({
    id: 'second',
    wikidata: 'Q200',
  });

  assert.equal(
    deduplicateRoutePlaces([first, second]).length,
    2,
  );
});

test('Handles empty place lists', () => {
  assert.deepEqual(
    deduplicateRoutePlaces([]),
    [],
  );
});

test('Removes nearby duplicates differing by conjunction', () => {
  const first = createPlace({
    id: 'museum-1',
    name: 'Mehmet Akif Ersoy Evi ve Müzesi',
    latitude: 39.9326399,
    longitude: 32.8648692,
    category: 'touristic',
    wikidata: 'Q6086284',
    wikipedia: 'tr:Mehmet Akif Ersoy Müze Evi',
  });

  const second = createPlace({
    id: 'museum-2',
    name: 'Mehmet Akif Ersoy Evi Müzesi',
    latitude: 39.9326084,
    longitude: 32.8648649,
    category: 'touristic',
  });

  const result = deduplicateRoutePlaces([
    second,
    first,
  ]);

  assert.equal(result.length, 1);
  assert.equal(result[0].id, 'museum-1');
});

test('Preserves distant places with similar names', () => {
  const first = createPlace({
    id: 'first',
    name: 'Mehmet Akif Ersoy Evi ve Müzesi',
    latitude: 39.9326399,
  });

  const second = createPlace({
    id: 'second',
    name: 'Mehmet Akif Ersoy Evi Müzesi',
    latitude: 39.9426399,
  });

  assert.equal(
    deduplicateRoutePlaces([first, second]).length,
    2,
  );
});

test('Preserves nearby places with different names', () => {
  const first = createPlace({
    id: 'first',
    name: 'Anıtkabir Zafer Kulesi',
  });

  const second = createPlace({
    id: 'second',
    name: 'Anıtkabir Barış Kulesi',
  });

  assert.equal(
    deduplicateRoutePlaces([first, second]).length,
    2,
  );
});
