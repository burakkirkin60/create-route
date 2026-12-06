import { ServiceUnavailableException } from '@nestjs/common';

import type {
  PlacesRequestBudgetRepository,
} from './places-request-budget.repository.js';

export class PlacesRequestBudget {
  constructor(
    private readonly repository: Pick<
      PlacesRequestBudgetRepository,
      'tryConsume'
    >,
    private readonly dailyLimit = 2500,
  ) {}

  async tryConsume(now = new Date()): Promise<boolean> {
    const day = now.toISOString().slice(0, 10);

    try {
      return await this.repository.tryConsume(
        day,
        this.dailyLimit,
      );
    } catch {
      throw new ServiceUnavailableException(
        'Places API request budget is unavailable.',
      );
    }
  }
}