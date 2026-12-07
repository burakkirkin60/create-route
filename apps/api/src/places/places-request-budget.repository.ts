import { Injectable, OnModuleInit } from '@nestjs/common';

import { DatabaseService } from '../database/database.service.js';

@Injectable()
export class PlacesRequestBudgetRepository implements OnModuleInit {
  constructor(
    private readonly databaseService: DatabaseService,
  ) {}

  async onModuleInit(): Promise<void> {
    await this.databaseService.execute(`
      CREATE TABLE IF NOT EXISTS api_usage (
        provider VARCHAR(32) NOT NULL,
        usage_date DATE NOT NULL,
        request_count INT NOT NULL DEFAULT 0,
        PRIMARY KEY (provider, usage_date)
      ) ENGINE=InnoDB
    `);
  }

  async tryConsume(
    day: string,
    dailyLimit: number,
  ): Promise<boolean> {
    await this.databaseService.execute(
      `
        INSERT INTO api_usage (
          provider,
          usage_date,
          request_count
        )
        VALUES (?, ?, 0)
        ON DUPLICATE KEY UPDATE
          request_count = request_count
      `,
      ['geoapify', day],
    );

    const result = await this.databaseService.execute(
      `
        UPDATE api_usage
        SET request_count = request_count + 1
        WHERE provider = ?
          AND usage_date = ?
          AND request_count < ?
      `,
      ['geoapify', day, dailyLimit],
    );

    return result.affectedRows === 1;
  }
}