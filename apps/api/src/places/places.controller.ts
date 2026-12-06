import {
  Body,
  Controller,
  HttpCode,
  HttpStatus,
  Post,
} from '@nestjs/common';

import { PlacesService } from './places.service.js';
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

    return this.placesEnrichmentService.enrich(
      request,
    );
  }
}
