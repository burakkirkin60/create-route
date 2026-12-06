export class PlacesRequestBudget {
  private currentDay = '';
  private usedRequests = 0;

  constructor(
    private readonly dailyLimit = 2500,
  ) {}

  tryConsume(now = new Date()): boolean {
    const day = now.toISOString().slice(0, 10);

    if (this.currentDay !== day) {
      this.currentDay = day;
      this.usedRequests = 0;
    }

    if (this.usedRequests >= this.dailyLimit) {
      return false;
    }

    this.usedRequests++;

    return true;
  }
}
