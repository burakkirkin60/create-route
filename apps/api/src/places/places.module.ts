import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { DatabaseModule } from '../database/database.module.js';
import { PlacesController } from './places.controller.js';
import { PlacesService } from './places.service.js';
import { PlacesRouteService } from './places-route.service.js';
import { PlacesEnrichmentService } from './places-enrichment.service.js';
import { PlacesRequestBudgetRepository } from './places-request-budget.repository.js';

@Module({
  imports: [ConfigModule, DatabaseModule],

  controllers: [PlacesController],

  providers: [
    PlacesService,
    PlacesRouteService,
    PlacesEnrichmentService,
    PlacesRequestBudgetRepository,
  ],

  exports: [
    PlacesService,
    PlacesRouteService,
    PlacesEnrichmentService,
  ],
})
export class PlacesModule { }
