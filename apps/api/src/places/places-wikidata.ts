import { haversineDistanceMeters } from './places-route.utils.js';
export interface WikidataPlace {
  id: string;
  turkishWikipedia: string | null;
  englishWikipedia: string | null;
  imageFileName: string | null;
}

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

function readString(value: unknown): string | null {
  return typeof value === 'string'
    ? value.trim() || null
    : null;
}

export function isValidWikidataId(
  id: string | null,
): id is string {
  return (
    typeof id === 'string' &&
    /^Q[1-9][0-9]*$/.test(id)
  );
}

export function buildWikidataUrl(
  id: string | null,
): URL | null {
  if (!isValidWikidataId(id)) {
    return null;
  }

  const url = new URL(
    'https://www.wikidata.org/w/api.php',
  );

  url.searchParams.set('action', 'wbgetentities');
  url.searchParams.set('ids', id);
  url.searchParams.set('props', 'sitelinks|claims');
  url.searchParams.set('sitefilter', 'trwiki|enwiki');
  url.searchParams.set('format', 'json');

  return url;
}

function readWikipediaReference(
  sitelinks: Record<string, unknown> | null,
  language: 'tr' | 'en',
): string | null {
  const link = asRecord(
    sitelinks?.[`${language}wiki`],
  );

  const title = readString(link?.title);

  return title && !title.includes('|')
    ? `${language}:${title}`
    : null;
}

function readImageFileName(
  claims: Record<string, unknown> | null,
): string | null {
  const images = claims?.P18;

  if (!Array.isArray(images)) {
    return null;
  }

  let normalImage: string | null = null;

  for (const item of images) {
    const statement = asRecord(item);

    if (
      !statement ||
      !['preferred', 'normal'].includes(
        String(statement.rank),
      )
    ) {
      continue;
    }

    const snak = asRecord(statement.mainsnak);

    if (snak?.snaktype !== 'value') {
      continue;
    }

    const dataValue = asRecord(snak.datavalue);
    const fileName = readString(dataValue?.value);

    if (
      !fileName ||
      fileName.includes('|')
    ) {
      continue;
    }

    if (statement.rank === 'preferred') {
      return fileName;
    }

    normalImage ??= fileName;
  }

  return normalImage;
}

export function parseWikidataResponse(
  rawData: unknown,
  id: string,
): WikidataPlace | null {
  if (!isValidWikidataId(id)) {
    return null;
  }

  const data = asRecord(rawData);
  const entities = asRecord(data?.entities);
  const entity = asRecord(entities?.[id]);

  if (
    !entity ||
    Object.hasOwn(entity, 'missing') ||
    entity.id !== id
  ) {
    return null;
  }

  const sitelinks = asRecord(entity.sitelinks);
  const claims = asRecord(entity.claims);

  return {
    id,

    turkishWikipedia: readWikipediaReference(
      sitelinks,
      'tr',
    ),

    englishWikipedia: readWikipediaReference(
      sitelinks,
      'en',
    ),

    imageFileName: readImageFileName(claims),
  };
}
export function buildWikidataNameSearchUrl(
  name: string,
): URL | null {
  const value = name.trim();

  if (
    value.length < 4 ||
    value.length > 512 ||
    /[\u0000-\u001f\u007f|]/.test(value)
  ) {
    return null;
  }

  const url = new URL(
    'https://www.wikidata.org/w/api.php',
  );

  url.searchParams.set('action', 'wbsearchentities');
  url.searchParams.set('search', value);
  url.searchParams.set('language', 'tr');
  url.searchParams.set('uselang', 'tr');
  url.searchParams.set('type', 'item');
  url.searchParams.set('limit', '10');
  url.searchParams.set('format', 'json');

  return url;
}

export function buildWikidataCandidatesUrl(
  rawData: unknown,
): URL | null {
  const data = asRecord(rawData);

  if (!Array.isArray(data?.search)) {
    return null;
  }

  const ids = new Set<string>();

  for (const item of data.search.slice(0, 10)) {
    const id = readString(asRecord(item)?.id);

    if (isValidWikidataId(id)) {
      ids.add(id);
    }
  }

  if (ids.size === 0) {
    return null;
  }

  const url = new URL(
    'https://www.wikidata.org/w/api.php',
  );

  url.searchParams.set('action', 'wbgetentities');
  url.searchParams.set('ids', [...ids].join('|'));

  url.searchParams.set(
    'props',
    'labels|aliases|claims|sitelinks',
  );

  url.searchParams.set('languages', 'tr|en');
  url.searchParams.set('sitefilter', 'trwiki|enwiki');
  url.searchParams.set('format', 'json');

  return url;
}
function normalizePlaceName(value: string): string {
  return value
    .normalize('NFKD')
    .toLowerCase()
    .replace(/\p{M}/gu, '')
    .replace(/ı/g, 'i')
    .replace(/[^\p{L}\p{N}]+/gu, ' ')
    .trim();
}

export function findWikidataPlace(
  rawData: unknown,
  name: string,
  latitude: number,
  longitude: number,
): WikidataPlace | null {
  const expectedName = normalizePlaceName(name);

  if (
    expectedName.length < 4 ||
    !Number.isFinite(latitude) ||
    !Number.isFinite(longitude) ||
    Math.abs(latitude) > 90 ||
    Math.abs(longitude) > 180
  ) {
    return null;
  }

  const data = asRecord(rawData);
  const entities = asRecord(data?.entities);

  if (!entities) {
    return null;
  }

  const matches: WikidataPlace[] = [];

  for (const id of Object.keys(entities).slice(0, 10)) {
    if (!isValidWikidataId(id)) {
      continue;
    }

    const entity = asRecord(entities[id]);

    if (!entity) {
      continue;
    }

    const labels = asRecord(entity.labels);
    const aliases = asRecord(entity.aliases);
    const names: string[] = [];

    for (const language of ['tr', 'en']) {
      const label = readString(
        asRecord(labels?.[language])?.value,
      );

      if (label) {
        names.push(label);
      }

      const alternatives = aliases?.[language];

      if (Array.isArray(alternatives)) {
        for (const item of alternatives) {
          const alias = readString(
            asRecord(item)?.value,
          );

          if (alias) {
            names.push(alias);
          }
        }
      }
    }

    if (!names.some(value =>
      normalizePlaceName(value) === expectedName,
    )) {
      continue;
    }

    const claims = asRecord(entity.claims);
    const coordinates = claims?.P625;

    if (!Array.isArray(coordinates)) {
      continue;
    }

    const locationMatches = coordinates.some(item => {
      const statement = asRecord(item);

      if (
        !statement ||
        !['normal', 'preferred'].includes(
          String(statement.rank),
        )
      ) {
        return false;
      }

      const snak = asRecord(statement.mainsnak);

      if (snak?.snaktype !== 'value') {
        return false;
      }

      const dataValue = asRecord(snak.datavalue);
      const position = asRecord(dataValue?.value);

      const lat = position?.latitude;
      const lon = position?.longitude;

      if (
        typeof lat !== 'number' ||
        typeof lon !== 'number' ||
        !Number.isFinite(lat) ||
        !Number.isFinite(lon) ||
        Math.abs(lat) > 90 ||
        Math.abs(lon) > 180 ||
        ![
          'http://www.wikidata.org/entity/Q2',
          'https://www.wikidata.org/entity/Q2',
        ].includes(String(position?.globe))
      ) {
        return false;
      }

      return haversineDistanceMeters(
        [longitude, latitude],
        [lon, lat],
      ) <= 500;
    });

    if (!locationMatches) {
      continue;
    }

    const place = parseWikidataResponse(
      rawData,
      id,
    );

    if (place) {
      matches.push(place);
    }
  }

  return matches.length === 1
    ? matches[0]
    : null;
}