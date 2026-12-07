import { haversineDistanceMeters } from './places-route.utils.js';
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
    .normalize('NFKD')
    .toLowerCase()
    .replace(/\p{M}/gu, '')
    .replace(/ı/g, 'i')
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
export function buildWikipediaNameSearchUrl(
  name: string,
): URL | null {
  const title = name.trim();

  if (
    title.length < 4 ||
    title.length > 512 ||
    /[\u0000-\u001f\u007f|]/.test(title)
  ) {
    return null;
  }

  const url = new URL(
    'https://tr.wikipedia.org/w/api.php',
  );

  url.searchParams.set('action', 'query');
  url.searchParams.set('generator', 'search');
  url.searchParams.set('gsrsearch', title);
  url.searchParams.set('gsrnamespace', '0');
  url.searchParams.set('gsrlimit', '10');

  url.searchParams.set(
    'prop',
    'coordinates|redirects|pageprops',
  );

  url.searchParams.set('coprimary', 'primary');
  url.searchParams.set('rdnamespace', '0');
  url.searchParams.set('rdlimit', '20');
  url.searchParams.set('ppprop', 'disambiguation');
  url.searchParams.set('format', 'json');
  url.searchParams.set('formatversion', '2');

  return url;
}
export function findWikipediaNameReference(
  rawData: unknown,
  name: string,
  latitude: number,
  longitude: number,
): string | null {
  const expectedName = normalizeName(name);

  if (
    expectedName.length < 4 ||
    !buildWikipediaGeoSearchUrl(latitude, longitude)
  ) {
    return null;
  }

  const data = asRecord(rawData);
  const query = asRecord(data?.query);

  if (!Array.isArray(query?.pages)) {
    return null;
  }

  const matches = new Set<string>();

  for (const item of query.pages.slice(0, 10)) {
    const page = asRecord(item);

    if (
      !page ||
      page.ns !== 0 ||
      page.missing ||
      page.invalid ||
      typeof page.title !== 'string'
    ) {
      continue;
    }

    const properties = asRecord(page.pageprops);

    if (properties && 'disambiguation' in properties) {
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

    const names = [title];

    if (Array.isArray(page.redirects)) {
      for (const item of page.redirects) {
        const redirect = asRecord(item);

        if (typeof redirect?.title === 'string') {
          names.push(redirect.title);
        }
      }
    }

    const nameMatches = names.some(candidate =>
      normalizeName(candidate) === expectedName,
    );

    if (!nameMatches) {
      continue;
    }

    if (!Array.isArray(page.coordinates)) {
      continue;
    }

    const locationMatches = page.coordinates.some(item => {
      const coordinate = asRecord(item);
      const lat = coordinate?.lat;
      const lon = coordinate?.lon;

      if (
        typeof lat !== 'number' ||
        typeof lon !== 'number' ||
        !buildWikipediaGeoSearchUrl(lat, lon)
      ) {
        return false;
      }

      return haversineDistanceMeters(
        [longitude, latitude],
        [lon, lat],
      ) <= SEARCH_RADIUS_METERS;
    });

    if (locationMatches) {
      matches.add(title);
    }
  }

  if (matches.size !== 1) {
    return null;
  }

  return `tr:${Array.from(matches)[0]}`;
}