/// <reference types="node" />

import { strict as assert } from 'node:assert';
import { test } from 'node:test';
import { ServiceUnavailableException } from '@nestjs/common';
import { PlacesRequestBudget } from './places-request-budget.js';

function createRepository() {
  const counts = new Map<string, number>();

  return {
    async tryConsume(
      day: string,
      dailyLimit: number,
    ): Promise<boolean> {
      const count = counts.get(day) ?? 0;

      if (count >= dailyLimit) {
        return false;
      }

      counts.set(day, count + 1);

      return true;
    },
  };
}

test('Allows requests within the daily budget', async () => {
  const budget = new PlacesRequestBudget(createRepository(), 2);
  const now = new Date('2026-12-05T10:00:00Z');

  assert.equal(await budget.tryConsume(now), true);
  assert.equal(await budget.tryConsume(now), true);
});

test('Rejects requests when daily budget is exhausted', async () => {
  const budget = new PlacesRequestBudget(createRepository(), 2);
  const now = new Date('2026-12-05T10:00:00Z');

  assert.equal(await budget.tryConsume(now), true);
  assert.equal(await budget.tryConsume(now), true);
  assert.equal(await budget.tryConsume(now), false);
  assert.equal(await budget.tryConsume(now), false);
});

test('Resets budget on the next UTC day', async () => {
  const budget = new PlacesRequestBudget(createRepository(), 1);

  const firstDay = new Date('2026-12-05T23:59:59Z');
  const nextDay = new Date('2026-12-06T00:00:00Z');

  assert.equal(await budget.tryConsume(firstDay), true);
  assert.equal(await budget.tryConsume(firstDay), false);

  assert.equal(await budget.tryConsume(nextDay), true);
  assert.equal(await budget.tryConsume(nextDay), false);
});

test('Uses the default daily budget of 2500 requests', async () => {
  const budget = new PlacesRequestBudget(createRepository());
  const now = new Date('2026-12-05T10:00:00Z');

  for (let i = 0; i < 2500; i++) {
    assert.equal(await budget.tryConsume(now), true);
  }

  assert.equal(await budget.tryConsume(now), false);
});

test('Preserves usage across recreated budget instances', async () => {
  const repository = createRepository();
  const now = new Date('2026-12-05T10:00:00Z');

  const firstBudget = new PlacesRequestBudget(repository, 2);

  assert.equal(await firstBudget.tryConsume(now), true);
  assert.equal(await firstBudget.tryConsume(now), true);

  const restartedBudget = new PlacesRequestBudget(repository, 2);

  assert.equal(await restartedBudget.tryConsume(now), false);
});

test('Rejects requests when the budget repository fails', async () => {
  const repository = {
    async tryConsume(): Promise<boolean> {
      throw new Error('Database unavailable');
    },
  };

  const budget = new PlacesRequestBudget(repository);

  await assert.rejects(
    () => budget.tryConsume(),
    ServiceUnavailableException,
  );
});