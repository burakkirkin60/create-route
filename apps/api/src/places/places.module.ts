import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';

import { PlacesController } from './places.controller.js';
import { PlacesService } from './places.service.js';
import { PlacesRouteService } from './places-route.service.js';
import { PlacesEnrichmentService } from './places-enrichment.service.js';

@Module({
  imports: [ConfigModule],

  controllers: [PlacesController],

  providers: [
    PlacesService,
    PlacesRouteService,
    PlacesEnrichmentService,
  ],

  exports: [
    PlacesService,
    PlacesRouteService,
    PlacesEnrichmentService,
  ],
})
export class PlacesModule {}
