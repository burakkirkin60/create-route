import { setTimeout as delay } from 'node:timers/promises';

interface CacheEntry {
  data: unknown;
  expiresAt: number;
}

const ALLOWED_HOSTS = new Set([
  'tr.wikipedia.org',
  'en.wikipedia.org',
  'commons.wikimedia.org',
  'www.wikidata.org',
]);

export class WikimediaClient {
  private readonly cache = new Map<string, CacheEntry>();

  private readonly inFlight =
    new Map<string, Promise<unknown>>();

  private readonly cacheTtlMs = 60 * 60 * 1000;
  private readonly maxCacheEntries = 500;
  private readonly requestIntervalMs = 1000;
  private readonly timeoutMs = 8000;
  private readonly maxPendingRequests = 8;

  private pendingRequests = 0;
  private nextRequestAt = 0;
  private blockedUntil = 0;

  private requestQueue: Promise<void> =
    Promise.resolve();

  constructor(
    private readonly contact: string,
    private readonly request: typeof fetch = fetch,
  ) { }

  getJson(url: URL): Promise<unknown> {
    if (!this.isAllowedUrl(url)) {
      return Promise.reject(
        new Error('Invalid Wikimedia API URL.'),
      );
    }

    if (
      !this.contact.trim() ||
      /[\r\n]/.test(this.contact)
    ) {
      return Promise.reject(
        new Error('Wikimedia contact is not configured.'),
      );
    }

    const key = url.toString();

    const cached = this.cache.get(key);

    if (cached) {
      if (cached.expiresAt > Date.now()) {
        return Promise.resolve(cached.data);
      }

      this.cache.delete(key);
    }

    const existing = this.inFlight.get(key);

    if (existing) {
      return existing;
    }

    if (Date.now() < this.blockedUntil) {
      return Promise.reject(
        new Error('Wikimedia API is temporarily unavailable.'),
      );
    }

    if (
      this.pendingRequests >= this.maxPendingRequests
    ) {
      return Promise.reject(
        new Error('Wikimedia request queue is full.'),
      );
    }

    this.pendingRequests++;

    const task = this.requestQueue
      .then(() => this.fetchJsonWithRetry(key))
      .then(data => {
        this.saveToCache(key, data);

        return data;
      });

    const tracked = task.finally(() => {
      this.pendingRequests--;
      this.inFlight.delete(key);
    });

    this.inFlight.set(key, tracked);

    this.requestQueue = tracked.then(
      () => undefined,
      () => undefined,
    );

    return tracked;
  }

  private isAllowedUrl(url: URL): boolean {
    return (
      url.protocol === 'https:' &&
      ALLOWED_HOSTS.has(url.hostname) &&
      url.pathname === '/w/api.php' &&
      !url.username &&
      !url.password &&
      !url.port
    );
  }

  private async fetchJsonWithRetry(
    url: string,
  ): Promise<unknown> {
    try {
      return await this.fetchJson(url);
    } catch (error) {
      const temporarySearchError =
        error instanceof Error &&
        error.message ===
          'Wikimedia API returned an error: cirrussearch-too-busy-error.';

      if (
        !temporarySearchError ||
        Date.now() < this.blockedUntil
      ) {
        throw error;
      }

      await delay(2000);

      return this.fetchJson(url);
    }
  }

  private async fetchJson(
    url: string,
  ): Promise<unknown> {
    if (Date.now() < this.blockedUntil) {
      throw new Error(
        'Wikimedia API is temporarily unavailable.',
      );
    }

    const waitMs = Math.max(
      0,
      this.nextRequestAt - Date.now(),
    );

    if (waitMs > 0) {
      await delay(waitMs);
    }

    this.nextRequestAt =
      Date.now() + this.requestIntervalMs;

    const response = await this.request(url, {
      method: 'GET',

      headers: {
        'User-Agent':
          `CreateRoute/0.1.0 (${this.contact.trim()})`,

        Accept: 'application/json',
      },

      redirect: 'error',

      signal: AbortSignal.timeout(this.timeoutMs),
    });

    if (
      response.status === 429 ||
      response.status === 503
    ) {
      this.applyRetryAfter(
        response.headers.get('Retry-After'),
      );
    }

    if (!response.ok) {
      await response.body?.cancel();

      throw new Error(
        `Wikimedia API returned HTTP ${response.status}.`,
      );
    }

    const data: unknown = await response.json();

    if (
      !data ||
      typeof data !== 'object' ||
      Array.isArray(data)
    ) {
      throw new Error(
        'Invalid Wikimedia API response.',
      );
    }

    const record = data as Record<string, unknown>;

    if (record.error || record.errors) {
      const errors = [
        record.error,
        ...(Array.isArray(record.errors)
          ? record.errors
          : []),
      ];

      const codes = errors.flatMap(error => {
        if (
          !error ||
          typeof error !== 'object' ||
          typeof error.code !== 'string'
        ) {
          return [];
        }

        return /^[a-zA-Z0-9_-]{1,80}$/.test(error.code)
          ? [error.code]
          : [];
      });

      const retryAfter =
        response.headers.get('Retry-After');

      const requiresBackoff = codes.some(code =>
        ['maxlag', 'ratelimited', 'readonly', 'readonly_lag']
          .includes(code),
      );

      if (requiresBackoff || retryAfter) {
        this.applyRetryAfter(retryAfter);
      }

      throw new Error(
        `Wikimedia API returned an error: ${codes.join(', ') || 'unknown'
        }.`,
      );
    }

    return data;
  }

  private applyRetryAfter(
    value: string | null,
  ): void {
    let waitMs = 60000;

    if (value?.trim()) {
      const seconds = Number(value);

      if (
        Number.isFinite(seconds) &&
        seconds >= 0
      ) {
        waitMs = seconds * 1000;
      } else {
        const retryDate = Date.parse(value);

        if (Number.isFinite(retryDate)) {
          waitMs = retryDate - Date.now();
        }
      }
    }

    this.blockedUntil = Math.max(
      this.blockedUntil,
      Date.now() + Math.max(5000, waitMs),
    );
  }

  private saveToCache(
    key: string,
    data: unknown,
  ): void {
    const now = Date.now();

    for (const [cachedKey, entry] of this.cache) {
      if (entry.expiresAt <= now) {
        this.cache.delete(cachedKey);
      }
    }

    if (this.cache.size >= this.maxCacheEntries) {
      const oldestKey =
        this.cache.keys().next().value;

      if (oldestKey !== undefined) {
        this.cache.delete(oldestKey);
      }
    }

    this.cache.set(key, {
      data,
      expiresAt: now + this.cacheTtlMs,
    });
  }
}
