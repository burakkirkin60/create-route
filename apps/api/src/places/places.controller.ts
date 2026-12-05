import {
  Body,
  Controller,
  HttpCode,
  HttpStatus,
  Post,
} from '@nestjs/common';

import { PlacesService } from './places.service.js';

import type {
  PlacesSearchRequest,
  GeoapifyPlacesResponse,
  PlaceRecommendation,
} from './places.types.js';

@Controller('places')
export class PlacesController {
  constructor(
    private readonly placesService: PlacesService,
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
}