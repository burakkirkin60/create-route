import {
  Injectable,
  ServiceUnavailableException,
} from '@nestjs/common';
import {
  RoutePlacesCache,
  buildRouteCacheKey,
} from './places-route-cache.js';
import { PlacesService } from './places.service.js';
import {
  readPlaceCategoryFilter,
  filterPlacesByCategory,
} from './places-filter.js';
import { normalizePlaces } from './places.mapper.js';
import { isRecommendedPlace } from './places-categories.js';
import { searchNearbyPages } from './places-pagination.js';

import {
  isLikelyRelevantPlace,
  deduplicateRoutePlaces,
} from './places-quality.js';
import {
  calculateRouteLengthMeters,
  sampleRoutePoints,
  calculateDistanceToRoute,
} from './places-route.utils.js';

import {
  validateRoutePlacesRequest,
} from './places-route.validation.js';

import type {
  PlaceRecommendation,
  RoutePlaceRecommendation,
  RoutePlacesSearchResponse,
} from './places.types.js';

@Injectable()
export class PlacesRouteService {
  private readonly routeCache =
    new RoutePlacesCache<RoutePlacesSearchResponse>();
  private readonly samplingIntervalMeters = 10000;
  private readonly maxSearchPoints = 120;
  private readonly maxSearchRadiusMeters = 50000;
  private readonly batchSize = 4;

  constructor(
    private readonly placesService: PlacesService,
  ) { }

  async searchAlongRoute(
    payload: unknown,
  ): Promise<RoutePlacesSearchResponse> {
    const request = validateRoutePlacesRequest(payload);

    const categoryFilter =
    readPlaceCategoryFilter(payload);

const cacheKey = buildRouteCacheKey(payload);

const cachedResult = this.routeCache.get(cacheKey);

if (cachedResult) {
    return {
        ...cachedResult,
        places: filterPlacesByCategory(
            cachedResult.places,
            categoryFilter,
        ),
    };
}

    const { coordinates } = request.geometry;
    const { radiusMeters } = request;

    const routeLengthMeters =
      calculateRouteLengthMeters(coordinates);

    const searchPoints = sampleRoutePoints(
      coordinates,
      this.samplingIntervalMeters,
      this.maxSearchPoints,
    );

    let maximumGap = 0;

    for (let i = 1; i < searchPoints.length; i++) {
      const gap =
        searchPoints[i].distanceFromStartMeters -
        searchPoints[i - 1].distanceFromStartMeters;

      maximumGap = Math.max(maximumGap, gap);
    }

    const requiredSearchRadius = Math.ceil(
      radiusMeters + maximumGap / 2,
    );

    const searchRadius = Math.min(
      requiredSearchRadius,
      this.maxSearchRadiusMeters,
    );

    const candidates = new Map<
      string,
      PlaceRecommendation
    >();

    let successfulSearchCount = 0;
    let failedSearchCount = 0;
    let saturatedSearchCount = 0;
    let pageRequestCount = 0;
    let failedPageCount = 0;
    let pageLimitReachedCount = 0;

    let firstError: unknown;
    let stopSearching = false;

    for (
      let i = 0;
      i < searchPoints.length;
      i += this.batchSize
    ) {
      const batch = searchPoints.slice(
        i,
        i + this.batchSize,
      );

      const results = await Promise.allSettled(
        batch.map(point =>
          searchNearbyPages(this.placesService, {
            latitude: point.latitude,
            longitude: point.longitude,
            radiusMeters: searchRadius,
          }),
        ),
      );

      for (const result of results) {
        if (result.status === 'rejected') {
          failedSearchCount++;
          pageRequestCount++;
          failedPageCount++;

          firstError ??= result.reason;

          if (
            result.reason instanceof
            ServiceUnavailableException
          ) {
            stopSearching = true;
          }

          continue;
        }

        successfulSearchCount++;

        pageRequestCount += result.value.pageRequestCount;
        failedPageCount += result.value.failedPageCount;

        if (result.value.pageLimitReached) {
          pageLimitReachedCount++;
        }

        if (!result.value.coverageComplete) {
          saturatedSearchCount++;
        }

        if (result.value.stopSearching) {
          stopSearching = true;
        }

        const places = normalizePlaces(result.value);

        for (const place of places) {
          if (
            !isRecommendedPlace(place.categories) ||
            !isLikelyRelevantPlace(place)
          ) {
            continue;
          }

          if (!candidates.has(place.id)) {
            candidates.set(place.id, place);
          }
        }
      }

      if (stopSearching) {
        break;
      }
    }

    if (successfulSearchCount === 0) {
      throw firstError ??
      new ServiceUnavailableException(
        'Unable to search places along the route.',
      );
    }

    const recommendations:
      RoutePlaceRecommendation[] = [];

    for (const place of candidates.values()) {
      const distance = calculateDistanceToRoute(
        [place.longitude, place.latitude],
        coordinates,
      );

      if (
        distance.distanceFromRouteMeters >
        radiusMeters
      ) {
        continue;
      }

      recommendations.push({
        ...place,

        distanceFromRouteMeters: Math.round(
          distance.distanceFromRouteMeters,
        ),

        distanceFromStartMeters: Math.round(
          distance.distanceFromStartMeters,
        ),
      });
    }

    const uniqueRecommendations =
      deduplicateRoutePlaces(recommendations);

    uniqueRecommendations.sort(
      (first, second) =>
        first.distanceFromRouteMeters -
        second.distanceFromRouteMeters ||
        first.distanceFromStartMeters -
        second.distanceFromStartMeters,
    );

    const response: RoutePlacesSearchResponse = {
    places: uniqueRecommendations,

      routeLengthMeters: Math.round(
        routeLengthMeters,
      ),

      searchedPointCount:
        successfulSearchCount + failedSearchCount,

      successfulSearchCount,
      failedSearchCount,
      radiusMeters,

      plannedSearchPointCount: searchPoints.length,
      pageRequestCount,
      failedPageCount,
      pageLimitReachedCount,
      searchRadiusMeters: searchRadius,
      radiusLimited: requiredSearchRadius > searchRadius,
      stoppedEarly:
        successfulSearchCount + failedSearchCount <
        searchPoints.length,

      coverageComplete:
        successfulSearchCount === searchPoints.length &&
        failedSearchCount === 0 &&
        saturatedSearchCount === 0 &&
        requiredSearchRadius <= searchRadius,
       };

    if (response.coverageComplete) {
      this.routeCache.set(cacheKey, response);
    }

    return {
      ...response,
      places: filterPlacesByCategory(
        response.places,
        categoryFilter,
      ),
    };
  }
}
