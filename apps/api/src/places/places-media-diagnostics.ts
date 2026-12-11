export class MediaDiagnostics {
  private readonly counts: Record<string, number> = Object.create(null);

  count(reason: string): void {
    this.counts[reason] = (this.counts[reason] ?? 0) + 1;
  }

  snapshot(): Record<string, number> {
    return { ...this.counts };
  }

  async getJson(url: URL | null, client: { getJson(url: URL): Promise<unknown> }): Promise<unknown> {
    if (!url) return null;
    const provider = url.hostname === 'commons.wikimedia.org' ? 'commons' :
      url.hostname === 'www.wikidata.org' ? 'wikidata' : 'wikipedia';
    this.count(`${provider}.lookups`);
    try {
      const data = await client.getJson(url);
      this.count(`${provider}.${data == null ? 'empty_response' : 'success'}`);
      return data;
    } catch (error) {
      const message = error instanceof Error ? error.message : '';
      const status = /HTTP (\d{3})\b/.exec(message)?.[1];
      const reason = status ? `http_${status}` : /queue is full/i.test(message) ? 'queue_full' :
        /temporarily unavailable/i.test(message) ? 'backoff' : /contact is not configured/i.test(message) ? 'missing_contact' :
        error instanceof Error && ['TimeoutError', 'AbortError'].includes(error.name) ? 'timeout' :
        /API returned an error/i.test(message) ? 'api_error' : 'request_error';
      this.count(`${provider}.${reason}`);
      return null;
    }
  }
}
