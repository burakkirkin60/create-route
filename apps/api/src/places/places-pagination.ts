import {
  ServiceUnavailableException,
} from '@nestjs/common';

import type {
  PlacesService,
} from './places.service.js';

import type {
  GeoapifyPlacesResponse,
  PlacesSearchRequest,
} from './places.types.js';

const PAGE_SIZE = 20;
const MAX_PAGES = 8;

interface PaginatedPlacesResponse
  extends GeoapifyPlacesResponse {
  coverageComplete: boolean;
  stopSearching: boolean;
  pageRequestCount: number;
  failedPageCount: number;
  pageLimitReached: boolean;
}

export async function searchNearbyPages(
  placesService: PlacesService,
  payload: PlacesSearchRequest,
): Promise<PaginatedPlacesResponse> {
  const features: unknown[] = [];

  for (let page = 0; page < MAX_PAGES; page++) {
    try {
      const response = await placesService.searchNearby(
        payload,
        page * PAGE_SIZE,
      );

      features.push(...response.features);

      if (response.features.length < PAGE_SIZE) {
        return {
          type: 'FeatureCollection',
          features,
          coverageComplete: true,
          stopSearching: false,
          pageRequestCount: page + 1,
          failedPageCount: 0,
          pageLimitReached: false,
        };
      }
    } catch (error) {
      if (page === 0) {
        throw error;
      }

      return {
        type: 'FeatureCollection',
        features,
        coverageComplete: false,
        stopSearching:
          error instanceof ServiceUnavailableException,
        pageRequestCount: page + 1,
        failedPageCount: 1,
        pageLimitReached: false,
      };
    }
  }

  return {
    type: 'FeatureCollection',
    features,
    coverageComplete: false,
    stopSearching: false,
    pageRequestCount: MAX_PAGES,
    failedPageCount: 0,
    pageLimitReached: true,
  };
}
