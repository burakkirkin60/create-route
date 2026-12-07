import type { OsmDescription } from './places-osm-description.js';
import {
  Body,
  Controller,
  HttpCode,
  HttpStatus,
  Post,
  Logger,
} from '@nestjs/common';

import { PlacesService } from './places.service.js';
import { haversineDistanceMeters } from './places-route.utils.js';
import { PlacesRouteService } from './places-route.service.js';
import { PlacesEnrichmentService } from './places-enrichment.service.js';

import {
  validatePlaceMediaRequest,
} from './places-media-request.js';

import type {
  PlacesSearchRequest,
  GeoapifyPlacesResponse,
  PlaceRecommendation,
  RoutePlacesSearchResponse,
  PlaceMediaInput,
} from './places.types.js';

@Controller('places')
export class PlacesController {
  constructor(
    private readonly placesService: PlacesService,
    private readonly placesRouteService: PlacesRouteService,
    private readonly placesEnrichmentService: PlacesEnrichmentService,
  ) {}

  @Post('nearby')
  @HttpCode(HttpStatus.OK)
  async searchNearby(
    @Body() payload: PlacesSearchRequest,
  ): Promise<GeoapifyPlacesResponse> {
    const result =
      await this.placesService.searchNearby(payload);

    return {
      type: result.type,
      features: result.features,
    };
  }

  @Post('nearby/normalized')
  @HttpCode(HttpStatus.OK)
  async searchNearbyNormalized(
    @Body() payload: PlacesSearchRequest,
  ): Promise<PlaceRecommendation[]> {
    return this.placesService.searchNearbyNormalized(
      payload,
    );
  }

  @Post('along-route')
  @HttpCode(HttpStatus.OK)
  async searchAlongRoute(
    @Body() payload: unknown,
  ): Promise<RoutePlacesSearchResponse> {
    return this.placesRouteService.searchAlongRoute(payload);
  }

  @Post('media')
  @HttpCode(HttpStatus.OK)
  async getPlaceMedia(
    @Body() payload: unknown,
  ): Promise<PlaceMediaInput> {
    const request =
      validatePlaceMediaRequest(payload);
    let fallbackDescription: OsmDescription | undefined;
    let mediaLocationHint: string | undefined;

    if (
      request.id &&
      !request.wikipedia &&
      !request.wikidata
    ) {
      try {
        const details =
          await this.placesService.getPlaceDetails(request.id);

        const locationMatches = details && (
          request.latitude === undefined ||
          request.longitude === undefined ||
          haversineDistanceMeters(
            [request.longitude, request.latitude],
            [details.longitude, details.latitude],
          ) <= 500
        );

        if (details && locationMatches) {
          mediaLocationHint = details.mediaLocationHint;
          if (details.description && details.descriptionSourceUrl && details.descriptionLicense && details.descriptionLicenseUrl) {
            fallbackDescription = {
              description: details.description,
              descriptionLanguage: details.descriptionLanguage ?? null,
              descriptionSourceUrl: details.descriptionSourceUrl,
              descriptionLicense: details.descriptionLicense,
              descriptionLicenseUrl: details.descriptionLicenseUrl,
            };
          }
          request.wikipedia ??= details.wikipedia;
          request.wikidata ??= details.wikidata;
          request.wikimediaCommons ??= details.wikimediaCommons;
          request.name ??= details.name;
          request.latitude ??= details.latitude;
          request.longitude ??= details.longitude;
        }
      } catch {
        Logger.warn(
          'Geoapify place details unavailable. Continuing media search.',
          'PlacesController',
        );
      }
    }

    return fallbackDescription || mediaLocationHint
      ? this.placesEnrichmentService.enrich(request, { description: fallbackDescription, locationHint: mediaLocationHint })
      : this.placesEnrichmentService.enrich(request);
  }
}
