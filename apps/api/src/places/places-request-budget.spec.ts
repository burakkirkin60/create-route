/// <reference types="node" />

import { strict as assert } from 'node:assert';
import { test } from 'node:test';
import { PlacesRequestBudget } from './places-request-budget.js';

test('Allows requests within the daily budget', () => {
  const budget = new PlacesRequestBudget(2);
  const now = new Date('2026-12-05T10:00:00Z');

  assert.equal(budget.tryConsume(now), true);
  assert.equal(budget.tryConsume(now), true);
});

test('Rejects requests when daily budget is exhausted', () => {
  const budget = new PlacesRequestBudget(2);
  const now = new Date('2026-12-05T10:00:00Z');

  assert.equal(budget.tryConsume(now), true);
  assert.equal(budget.tryConsume(now), true);
  assert.equal(budget.tryConsume(now), false);
  assert.equal(budget.tryConsume(now), false);
});

test('Resets budget on the next UTC day', () => {
  const budget = new PlacesRequestBudget(1);

  const firstDay = new Date('2026-12-05T23:59:59Z');
  const nextDay = new Date('2026-12-06T00:00:00Z');

  assert.equal(budget.tryConsume(firstDay), true);
  assert.equal(budget.tryConsume(firstDay), false);

  assert.equal(budget.tryConsume(nextDay), true);
  assert.equal(budget.tryConsume(nextDay), false);
});

test('Uses the default daily budget of 2500 requests', () => {
  const budget = new PlacesRequestBudget();
  const now = new Date('2026-12-05T10:00:00Z');

  for (let i = 0; i < 2500; i++) {
    assert.equal(budget.tryConsume(now), true);
  }

  assert.equal(budget.tryConsume(now), false);
});
