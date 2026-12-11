import { MediaDiagnostics } from './places-media-diagnostics.js';
import type { PlaceMediaInput } from './places.types.js';

import {
  buildWikimediaUrl,
  parseWikimediaResponse,
  buildWikimediaCategoryUrl,
  parseWikimediaCategoryResponse,
} from './places-wikimedia.js';

import type {
  WikimediaClient,
} from './places-wikimedia-client.js';

type Client = Pick<WikimediaClient, 'getJson'>;

function record(value: unknown): Record<string, unknown> {
  return value && typeof value === 'object' &&
    !Array.isArray(value)
    ? value as Record<string, unknown>
    : {};
}

function text(value: unknown): string | null {
  return typeof value === 'string'
    ? value.trim() || null
    : null;
}

function words(value: string): string[] {
  const aliases: Record<string, string> = {
    muzesi: 'museum',
    muze: 'museum',
    museums: 'museum',
    medresesi: 'madrasa',
    medrese: 'madrasa',
    madrasah: 'madrasa',
    madrasa: 'madrasa',
    kalesi: 'castle',
    kale: 'castle',
    camii: 'mosque',
    camisi: 'mosque',
    cami: 'mosque',
    aniti: 'monument',
    sarayi: 'palace',
  };

  return value
    .normalize('NFKD')
    .toLowerCase()
    .replace(/\p{M}/gu, '')
    .replace(/\u0131/g, 'i')
    .split(/[^\p{L}\p{N}]+/u)
    .filter(word =>
      word.length > 2 &&
      !/^\d/.test(word) &&
      ![
        'file', 'jpg', 'jpeg', 'png', 'webp',
        'the', 'and', 'turkey', 'turkiye',
      ].includes(word),
    )
    .map(word => aliases[word] ?? word);
}

export function matchesNearbyPhoto(
  name: string,
  title: string,
): boolean {
  const expected = [...new Set(words(name))];
  const actual = words(title);

  const generic = [
    'museum', 'mosque', 'castle',
    'madrasa', 'monument', 'palace',
    'building', 'historical',
  ];

  const hasDistinctiveName = expected.some(
    word => word.length >= 4 &&
      !generic.includes(word),
  );

  const excluded = [
    'map', 'drawing', 'painting',
    'coin', 'diagram', 'illustration',
    'decoration', 'reconstruction',
  ];

  return expected.length >= 2 &&
    hasDistinctiveName &&
    !actual.some(word => excluded.includes(word)) &&
    expected.every(word => actual.includes(word));
}

export async function completePlaceMedia<
  T extends PlaceMediaInput,
>(
  place: T,
  client: Client,
  diagnostics = new MediaDiagnostics(),
): Promise<T> {
  const result: T = { ...place };

  const getJson = (url: URL | null) => diagnostics.getJson(url, client);

  if (result.photoUrl && result.description) {
    return result;
  }

  if (
    result.wikidata &&
    /^Q[1-9][0-9]*$/.test(result.wikidata)
  ) {
    const url = new URL(
      'https://www.wikidata.org/w/api.php',
    );

    url.searchParams.set('action', 'wbgetentities');
    url.searchParams.set('ids', result.wikidata);
    url.searchParams.set('props', 'descriptions|claims');
    url.searchParams.set('languages', 'tr|en');
    url.searchParams.set('format', 'json');

    const data = record(await getJson(url));
    const entities = record(data.entities);
    const entity = record(entities[result.wikidata]);

    if (entity.id === result.wikidata) {
      const descriptions = record(entity.descriptions);

      if (!result.description) {
        for (const language of ['tr', 'en']) {
          const description = text(
            record(descriptions[language]).value,
          );

          if (!description) continue;

          result.description = description;
          result.descriptionLanguage = language;
          result.descriptionLicense = 'CC0';
          result.descriptionLicenseUrl =
            'https://creativecommons.org/publicdomain/zero/1.0/';
          result.descriptionSourceUrl =
            `https://www.wikidata.org/wiki/${result.wikidata}`;

          break;
        }
      }

      const categories = record(entity.claims).P373;

      if (!result.photoUrl && Array.isArray(categories)) {
        for (const item of categories.slice(0, 2)) {
          const statement = record(item);

          if (!['normal', 'preferred'].includes(
            String(statement.rank),
          )) continue;

          const snak = record(statement.mainsnak);

          if (snak.snaktype !== 'value') continue;

          const category = text(
            record(snak.datavalue).value,
          );

          if (!category) continue;

          const reference = `Category:${category}`;

          if (reference === result.wikimediaCommons) {
            continue;
          }

          const response = await getJson(
            buildWikimediaCategoryUrl(reference),
          );

          const photo = parseWikimediaCategoryResponse(
            response,
            reference,
            diagnostics,
          );

          if (photo) {
            result.photoUrl = photo.photoUrl;
            result.photoAuthor = photo.photoAuthor;
            result.photoLicense = photo.photoLicense;
            result.photoLicenseUrl = photo.photoLicenseUrl;
            result.photoSourceUrl = photo.photoSourceUrl;

            result.wikimediaCommons ??= reference;
            break;
          }
        }
      }
    }
  }

  if (
    !result.photoUrl &&
    result.name &&
    typeof result.latitude === 'number' &&
    typeof result.longitude === 'number' &&
    Number.isFinite(result.latitude) &&
    Number.isFinite(result.longitude) &&
    Math.abs(result.latitude) <= 90 &&
    Math.abs(result.longitude) <= 180
  ) {
    const url = new URL(
      'https://commons.wikimedia.org/w/api.php',
    );

    url.searchParams.set('action', 'query');
    url.searchParams.set('list', 'geosearch');
    url.searchParams.set('gsnamespace', '6');
    url.searchParams.set('gsprimary', 'all');
    url.searchParams.set('gsradius', '150');
    url.searchParams.set('gslimit', '50');
    url.searchParams.set(
      'gscoord',
      `${result.latitude}|${result.longitude}`,
    );
    url.searchParams.set('format', 'json');

    const data = record(await getJson(url));
    const candidates = record(data.query).geosearch;

    if (Array.isArray(candidates)) {
      const matches = candidates
        .slice(0, 50)
        .map(record)
        .filter(item => {
          diagnostics.count('commons.nearby_candidates');
          if (!(typeof item.title === 'string' && item.title.startsWith('File:'))) {
            diagnostics.count('commons.nearby_invalid_title'); return false;
          }
          if (!(typeof item.dist === 'number' && item.dist >= 0 && item.dist <= 150)) {
            diagnostics.count('commons.nearby_distance_mismatch'); return false;
          }
          if (!matchesNearbyPhoto(result.name!, item.title)) {
            diagnostics.count('commons.nearby_name_mismatch'); return false;
          }
          return true;
        })
        .sort((a, b) =>
          Number(a.dist) - Number(b.dist),
        )
        .slice(0, 3);

      for (const item of matches) {
        const title = String(item.title);

        const photo = parseWikimediaResponse(
          await getJson(buildWikimediaUrl(title)),
          diagnostics,
        );

        if (!photo) continue;

        result.photoUrl = photo.photoUrl;
        result.photoAuthor = photo.photoAuthor;
        result.photoLicense = photo.photoLicense;
        result.photoLicenseUrl = photo.photoLicenseUrl;
        result.photoSourceUrl = photo.photoSourceUrl;

        break;
      }
    }
  }

  return result;
}
