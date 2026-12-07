/// <reference types="node" />

import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import {
  isRecommendedPlace,
  RECOMMENDED_PLACE_CATEGORIES,
} from './places-categories.js';

test('Contains 25 unique recommended categories', () => {
  assert.equal(RECOMMENDED_PLACE_CATEGORIES.length, 25);

  assert.equal(
    new Set(RECOMMENDED_PLACE_CATEGORIES).size,
    25,
  );
});

test('Accepts historical places', () => {
  assert.equal(
    isRecommendedPlace(['tourism.sights.castle']),
    true,
  );

  assert.equal(
    isRecommendedPlace(['tourism.sights.archaeological_site']),
    true,
  );
});

test('Accepts museums and viewpoints', () => {
  assert.equal(
    isRecommendedPlace(['entertainment.museum']),
    true,
  );

  assert.equal(
    isRecommendedPlace(['tourism.attraction.viewpoint']),
    true,
  );
});

test('Rejects unrelated place categories', () => {
  assert.equal(
    isRecommendedPlace(['catering.restaurant']),
    false,
  );

  assert.equal(
    isRecommendedPlace(['tourism.sights.memorial.statue']),
    false,
  );

  assert.equal(
    isRecommendedPlace(['tourism']),
    false,
  );
});

test('Rejects places without categories', () => {
  assert.equal(isRecommendedPlace([]), false);
});
