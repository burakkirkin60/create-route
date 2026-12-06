import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { DatabaseModule } from './database/database.module.js';
import { HealthController } from './health.controller.js';
import { RoutesModule } from './routes/routes.module.js';
import { PlacesModule } from './places/places.module.js';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    DatabaseModule,
    RoutesModule,
    PlacesModule,
  ],
  controllers: [HealthController],
})
export class AppModule {}
