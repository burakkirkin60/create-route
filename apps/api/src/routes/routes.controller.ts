import { Body, Controller, Post } from '@nestjs/common';
import { RoutesService } from './routes.service.js';
import type {
  CalculateRouteRequest,
  CalculateRouteResponse,
} from './routes.types.js';

@Controller('routes')
export class RoutesController {
  constructor(private readonly routesService: RoutesService) {}

  @Post('calculate')
  async calculate(
    @Body() body: CalculateRouteRequest,
  ): Promise<CalculateRouteResponse> {
    return this.routesService.calculateRoute(body);
  }
}