const SEARCH_RADIUS_METERS = 500;
const SEARCH_LIMIT = 20;

function asRecord(
  value: unknown,
): Record<string, unknown> | null {
  if (
    !value ||
    typeof value !== 'object' ||
    Array.isArray(value)
  ) {
    return null;
  }

  return value as Record<string, unknown>;
}

function normalizeName(value: string): string {
  return value
    .normalize('NFC')
    .toLocaleLowerCase('tr-TR')
    .replace(/[^\p{L}\p{N}]+/gu, ' ')
    .trim();
}

export function buildWikipediaGeoSearchUrl(
  latitude: unknown,
  longitude: unknown,
): URL | null {
  if (
    typeof latitude !== 'number' ||
    typeof longitude !== 'number' ||
    !Number.isFinite(latitude) ||
    !Number.isFinite(longitude) ||
    latitude < -90 ||
    latitude > 90 ||
    longitude < -180 ||
    longitude > 180
  ) {
    return null;
  }

  const url = new URL(
    'https://tr.wikipedia.org/w/api.php',
  );

  url.searchParams.set('action', 'query');
  url.searchParams.set('list', 'geosearch');

  url.searchParams.set(
    'gscoord',
    `${latitude}|${longitude}`,
  );

  url.searchParams.set(
    'gsradius',
    String(SEARCH_RADIUS_METERS),
  );

  url.searchParams.set(
    'gslimit',
    String(SEARCH_LIMIT),
  );

  url.searchParams.set('gsnamespace', '0');
  url.searchParams.set('gsprimary', 'primary');

  url.searchParams.set('format', 'json');
  url.searchParams.set('formatversion', '2');

  return url;
}

export function findWikipediaReference(
  rawData: unknown,
  placeName: string,
): string | null {
  const expectedName = normalizeName(placeName);

  if (expectedName.length < 4) {
    return null;
  }

  const data = asRecord(rawData);
  const query = asRecord(data?.query);

  if (
    !query ||
    !Array.isArray(query.geosearch)
  ) {
    return null;
  }

  const matches = new Set<string>();

  for (const item of query.geosearch.slice(0, SEARCH_LIMIT)) {
    const page = asRecord(item);

    if (
      !page ||
      typeof page.title !== 'string' ||
      page.ns !== 0 ||
      typeof page.dist !== 'number' ||
      !Number.isFinite(page.dist) ||
      page.dist < 0 ||
      page.dist > SEARCH_RADIUS_METERS
    ) {
      continue;
    }

    const title = page.title.trim();

    if (
      !title ||
      title.length > 512 ||
      /[\u0000-\u001f\u007f|]/.test(title)
    ) {
      continue;
    }

    if (
      normalizeName(title) === expectedName
    ) {
      matches.add(title);
    }
  }

  if (matches.size !== 1) {
    return null;
  }

  const title = Array.from(matches)[0];

  return `tr:${title}`;
}
