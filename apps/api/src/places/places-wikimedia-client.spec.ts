/// <reference types="node" />

import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import { WikimediaClient } from './places-wikimedia-client.js';

const URL_1 = new URL(
  'https://tr.wikipedia.org/w/api.php?action=query&titles=Ankara',
);

const URL_2 = new URL(
  'https://tr.wikipedia.org/w/api.php?action=query&titles=Konya',
);

const CONTACT = 'developer@example.com';

test('Returns and caches successful responses', async () => {
  let calls = 0;

  const client = new WikimediaClient(
    CONTACT,
    async () => {
      calls++;

      return Response.json({
        query: { pages: [] },
      });
    },
  );

  const first = await client.getJson(URL_1);
  const second = await client.getJson(URL_1);

  assert.deepEqual(first, second);
  assert.equal(calls, 1);
});

test('Merges identical concurrent requests', async () => {
  let calls = 0;

  const client = new WikimediaClient(
    CONTACT,
    async () => {
      calls++;

      return Response.json({ success: true });
    },
  );

  const results = await Promise.all(
    Array.from(
      { length: 100 },
      () => client.getJson(URL_1),
    ),
  );

  assert.equal(results.length, 100);
  assert.equal(calls, 1);
});

test('Sends identifying request headers', async () => {
  const client = new WikimediaClient(
    CONTACT,
    async (_url, options) => {
      const headers = new Headers(
        options?.headers,
      );

      assert.equal(
        headers.get('User-Agent'),
        `CreateRoute/0.1.0 (${CONTACT})`,
      );

      assert.equal(
        headers.get('Accept'),
        'application/json',
      );

      return Response.json({ success: true });
    },
  );

  await client.getJson(URL_1);
});

test('Rejects untrusted API URLs', async () => {
  const client = new WikimediaClient(
    CONTACT,
    async () => {
      assert.fail('Unexpected external request');
    },
  );

  await assert.rejects(
    client.getJson(
      new URL('https://example.com/w/api.php'),
    ),
    /Invalid Wikimedia API URL/,
  );
});

test('Rejects missing contact information', async () => {
  const client = new WikimediaClient(
    '',
    async () => {
      assert.fail('Unexpected external request');
    },
  );

  await assert.rejects(
    client.getJson(URL_1),
    /contact is not configured/,
  );
});

test('Respects Retry-After after HTTP 429', async () => {
  let calls = 0;

  const client = new WikimediaClient(
    CONTACT,
    async () => {
      calls++;

      return new Response(null, {
        status: 429,
        headers: {
          'Retry-After': '60',
        },
      });
    },
  );

  await assert.rejects(
    client.getJson(URL_1),
    /HTTP 429/,
  );

  await assert.rejects(
    client.getJson(URL_2),
    /temporarily unavailable/,
  );

  assert.equal(calls, 1);
});

test('Does not cache failed requests', async () => {
  let calls = 0;

  const client = new WikimediaClient(
    CONTACT,
    async () => {
      calls++;

      if (calls === 1) {
        throw new Error('Network failure');
      }

      return Response.json({ success: true });
    },
  );

  await assert.rejects(
    client.getJson(URL_1),
    /Network failure/,
  );

  assert.deepEqual(
    await client.getJson(URL_1),
    { success: true },
  );

  assert.equal(calls, 2);
});

test('Rejects API errors returned with HTTP 200', async () => {
  const client = new WikimediaClient(
    CONTACT,
    async () => Response.json({
      error: {
        code: 'maxlag',
      },
    }),
  );

  await assert.rejects(
    client.getJson(URL_1),
    /API returned an error/,
  );
});

test('Limits request frequency', async () => {
  const requestTimes: number[] = [];

  const client = new WikimediaClient(
    CONTACT,
    async () => {
      requestTimes.push(Date.now());

      return Response.json({ success: true });
    },
  );

  await Promise.all([
    client.getJson(URL_1),
    client.getJson(URL_2),
  ]);

  assert.equal(requestTimes.length, 2);

  assert.ok(
    requestTimes[1] - requestTimes[0] >= 990,
  );
});
test('Does not block subsequent requests after ordinary API errors', async () => {
  let calls = 0;

  const client = new WikimediaClient(
    CONTACT,
    async () => {
      calls++;

      if (calls === 1) {
        return Response.json({
          error: {
            code: 'invalidparammix',
          },
        });
      }

      return Response.json({ success: true });
    },
  );

  await assert.rejects(
    client.getJson(URL_1),
    /invalidparammix/,
  );

  assert.deepEqual(
    await client.getJson(URL_2),
    { success: true },
  );

  assert.equal(calls, 2);
});

test('Blocks subsequent requests after maxlag errors', async () => {
  let calls = 0;

  const client = new WikimediaClient(
    CONTACT,
    async () => {
      calls++;

      return Response.json({
        error: {
          code: 'maxlag',
        },
      });
    },
  );

  await assert.rejects(
    client.getJson(URL_1),
    /maxlag/,
  );

  await assert.rejects(
    client.getJson(URL_2),
    /temporarily unavailable/,
  );

  assert.equal(calls, 1);
});

test('Blocks subsequent requests after rate limit errors in arrays', async () => {
  let calls = 0;

  const client = new WikimediaClient(
    CONTACT,
    async () => {
      calls++;

      return Response.json({
        errors: [
          {
            code: 'ratelimited',
          },
        ],
      });
    },
  );

  await assert.rejects(
    client.getJson(URL_1),
    /ratelimited/,
  );

  await assert.rejects(
    client.getJson(URL_2),
    /temporarily unavailable/,
  );

  assert.equal(calls, 1);
});

test('Retries temporary Wikimedia search errors once', async () => {
  let calls = 0;

  const client = new WikimediaClient(
    CONTACT,
    async () => {
      calls++;

      if (calls === 1) {
        return Response.json({
          error: {
            code: 'cirrussearch-too-busy-error',
          },
        });
      }

      return Response.json({ success: true });
    },
  );

  assert.deepEqual(
    await client.getJson(URL_1),
    { success: true },
  );

  assert.equal(calls, 2);
});

test('Limits temporary search retries to one attempt', async () => {
  let calls = 0;

  const client = new WikimediaClient(
    CONTACT,
    async () => {
      calls++;

      return Response.json({
        error: {
          code: 'cirrussearch-too-busy-error',
        },
      });
    },
  );

  await assert.rejects(
    client.getJson(URL_1),
    /cirrussearch-too-busy-error/,
  );

  assert.equal(calls, 2);
});
