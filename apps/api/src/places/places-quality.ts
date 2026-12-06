import { haversineDistanceMeters } from './places-route.utils.js';

import type {
  PlaceRecommendation,
  RoutePlaceRecommendation,
} from './places.types.js';

function normalizeText(value: string): string {
  return value
    .normalize('NFKD')
    .toLowerCase()
    .replace(/\p{M}/gu, '')
    .replace(/ı/g, 'i')
    .replace(/[^\p{L}\p{N}]+/gu, ' ')
    .trim();
}

function hasReference(place: PlaceRecommendation): boolean {
  return Boolean(
    place.wikipedia ||
    place.wikidata ||
    place.wikimediaCommons
  );
}

export function isLikelyRelevantPlace(
  place: PlaceRecommendation,
): boolean {
  const name = normalizeText(place.name);

  if (!name) {
    return false;
  }

  if (hasReference(place)) {
    return true;
  }

  const commercialPattern =
    /\b(hotel|otel|hostel|motel|pansiyon|einkaufszentrum|avm|shopping mall)\b/;

  if (commercialPattern.test(name)) {
    return false;
  }

  if (/\bev$/.test(name)) {
    return false;
  }

  return true;
}

function metadataScore(
  place: PlaceRecommendation,
): number {
  return (
    (place.wikidata ? 4 : 0) +
    (place.wikipedia ? 3 : 0) +
    (place.wikimediaCommons ? 2 : 0) +
    (place.description ? 1 : 0) +
    (place.photoUrl ? 1 : 0) +
    (place.address ? 1 : 0)
  );
}

function isDuplicate(
  first: PlaceRecommendation,
  second: PlaceRecommendation,
): boolean {
  if (first.id === second.id) {
    return true;
  }

  if (first.wikidata && second.wikidata) {
    return first.wikidata === second.wikidata;
  }

  const firstName = normalizeText(first.name);
  const secondName = normalizeText(second.name);

  const distance = haversineDistanceMeters(
    [first.longitude, first.latitude],
    [second.longitude, second.latitude],
  );

  if (firstName !== secondName) {
    const firstWords = firstName
      .split(' ')
      .filter(word => word !== 've');

    const secondWords = secondName
      .split(' ')
      .filter(word => word !== 've');

    const conflictingWikipedia = Boolean(
      first.wikipedia &&
      second.wikipedia &&
      first.wikipedia !== second.wikipedia,
    );

    return (
      distance <= 10 &&
      first.category === second.category &&
      !conflictingWikipedia &&
      firstWords.length >= 3 &&
      firstWords.join(' ') === secondWords.join(' ')
    );
  }

  if (distance <= 25) {
    return true;
  }

  const sameAddress = Boolean(
    first.address &&
    second.address &&
    normalizeText(first.address) ===
      normalizeText(second.address)
  );

  return sameAddress && distance <= 300;
}

export function deduplicateRoutePlaces(
  places: RoutePlaceRecommendation[],
): RoutePlaceRecommendation[] {
  const unique: RoutePlaceRecommendation[] = [];

  for (const place of places) {
    const duplicateIndex = unique.findIndex(
      existing => isDuplicate(existing, place),
    );

    if (duplicateIndex === -1) {
      unique.push(place);
      continue;
    }

    if (
      metadataScore(place) >
      metadataScore(unique[duplicateIndex])
    ) {
      unique[duplicateIndex] = place;
    }
  }

  return unique;
}
