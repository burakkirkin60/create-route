import { createHash } from 'node:crypto';

export function buildRouteCacheKey(
    payload: unknown,
): string {
    const body = payload as {
        geometry: {
            coordinates: unknown;
        };
        radiusMeters?: number;
    };

    const data = JSON.stringify([
        body.geometry.coordinates,
        body.radiusMeters ?? 5000,
    ]);

    return createHash('sha256')
        .update(data)
        .digest('hex');
}

export class RoutePlacesCache<T> {
    private readonly entries = new Map<
        string,
        {
            value: T;
            expiresAt: number;
        }
    >();

    constructor(
        private readonly ttlMs = 300000,
        private readonly maxEntries = 20,
        private readonly now: () => number = Date.now,
    ) {}

    get(key: string): T | undefined {
        const entry = this.entries.get(key);

        if (!entry) {
            return undefined;
        }

        if (entry.expiresAt <= this.now()) {
            this.entries.delete(key);
            return undefined;
        }

        return structuredClone(entry.value);
    }

    set(key: string, value: T): void {
        this.entries.delete(key);

        while (
            this.entries.size >= this.maxEntries
        ) {
            const oldest =
                this.entries.keys().next().value;

            if (oldest === undefined) {
                break;
            }

            this.entries.delete(oldest);
        }

        this.entries.set(key, {
            value: structuredClone(value),
            expiresAt: this.now() + this.ttlMs,
        });
    }
}
