/// <reference types="node" />

import 'reflect-metadata';
import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import type { DatabaseService } from '../database/database.service.js';

import {
  PlacesRequestBudgetRepository,
} from './places-request-budget.repository.js';

function createRepository(affectedRows = 1) {
  const calls: {
    sql: string;
    parameters: (string | number)[];
  }[] = [];

  const database = {
    async execute(
      sql: string,
      parameters: (string | number)[] = [],
    ) {
      calls.push({ sql, parameters });

      return { affectedRows };
    },
  } as unknown as DatabaseService;

  return {
    repository: new PlacesRequestBudgetRepository(database),
    calls,
  };
}

test('Creates the usage table during initialization', async () => {
  const { repository, calls } = createRepository();

  await repository.onModuleInit();

  assert.equal(calls.length, 1);

  assert.match(
    calls[0].sql,
    /CREATE TABLE IF NOT EXISTS api_usage/i,
  );

  assert.match(
    calls[0].sql,
    /PRIMARY KEY \(provider, usage_date\)/i,
  );
});

test('Consumes budget using an atomic conditional update', async () => {
  const { repository, calls } = createRepository();

  const result = await repository.tryConsume(
    '2026-12-06',
    2500,
  );

  assert.equal(result, true);
  assert.equal(calls.length, 2);

  assert.match(
    calls[0].sql,
    /ON DUPLICATE KEY UPDATE/i,
  );

  assert.deepEqual(
    calls[0].parameters,
    ['geoapify', '2026-12-06'],
  );

  assert.match(
    calls[1].sql,
    /request_count = request_count \+ 1/i,
  );

  assert.match(
    calls[1].sql,
    /request_count < \?/i,
  );

  assert.deepEqual(
    calls[1].parameters,
    ['geoapify', '2026-12-06', 2500],
  );
});

test('Rejects requests when no usage row is updated', async () => {
  const { repository } = createRepository(0);

  const result = await repository.tryConsume(
    '2026-12-06',
    2500,
  );

  assert.equal(result, false);
});

test('Propagates database errors to the budget service', async () => {
  const database = {
    async execute() {
      throw new Error('Database unavailable');
    },
  } as unknown as DatabaseService;

  const repository =
    new PlacesRequestBudgetRepository(database);

  await assert.rejects(
    () => repository.tryConsume('2026-12-06', 2500),
    /Database unavailable/,
  );
});