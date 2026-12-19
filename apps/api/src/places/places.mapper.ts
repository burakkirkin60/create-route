import type {
  GeoapifyPlacesResponse,
  PlaceRecommendation,
} from './places.types.js';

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
  if (typeof value !== 'string') {
    return null;
  }

  return value.trim() || null;
}

export function normalizePlaces(
  response: GeoapifyPlacesResponse,
): PlaceRecommendation[] {
  const places = new Map<string, PlaceRecommendation>();

  for (const feature of response.features) {
    const item = asRecord(feature);
    const properties = asRecord(item?.properties);

    if (!properties) {
      continue;
    }

    const id = readString(properties.place_id);
    const name = readString(properties.name);

    const latitude = properties.lat;
    const longitude = properties.lon;

    if (!id || !name) {
      continue;
    }

    if (
      typeof latitude !== 'number' ||
      !Number.isFinite(latitude) ||
      latitude < -90 ||
      latitude > 90 ||
      typeof longitude !== 'number' ||
      !Number.isFinite(longitude) ||
      longitude < -180 ||
      longitude > 180
    ) {
      continue;
    }

    if (places.has(id)) {
      continue;
    }

    const categories = Array.isArray(properties.categories)
      ? properties.categories.filter(
        (category): category is string =>
          typeof category === 'string',
      )
      : [];

    const historic = asRecord(properties.historic);
    const historicType = readString(historic?.type);

    const media = asRecord(properties.wiki_and_media);
    const source = asRecord(properties.datasource);

    const place: PlaceRecommendation = {
      id,
      name,
      latitude,
      longitude,

      category:
        historicType !== 'no' &&
          (
            Boolean(historicType) ||
            categories.some(category =>
              [
                'tourism.sights.archaeological_site',
                'tourism.sights.castle',
                'tourism.sights.fort',
                'tourism.sights.ruines',
                'tourism.sights.battlefield',
                'tourism.sights.city_gate',
                'tourism.sights.memorial.tomb',
                'tourism.sights.memorial.necropolis',
                'tourism.sights.memorial.tumulus',
              ].some(historical =>
                category === historical ||
                category.startsWith(`${historical}.`)
              )
            )
          )
          ? 'historical'
          : 'touristic',

      categories,

      address: readString(properties.formatted),
      description: null,
      photoUrl: null,

      wikipedia: readString(media?.wikipedia),
      wikidata: readString(media?.wikidata),
      wikimediaCommons: readString(
        media?.wikimedia_commons,
      ),

      attribution: readString(source?.attribution),
      sourceLicense: readString(source?.license),
      sourceUrl: readString(source?.url),
    };

    places.set(id, place);
  }

  return Array.from(places.values());
}
