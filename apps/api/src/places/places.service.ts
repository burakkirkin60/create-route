import { osmDescription, geoapifyMediaLocation } from './places-osm-description.js';
import {
    BadGatewayException,
    BadRequestException,
    GatewayTimeoutException,
    Injectable,
    ServiceUnavailableException,
} from '@nestjs/common';

import { ConfigService } from '@nestjs/config';

import { PlacesRequestBudget } from './places-request-budget.js';
import { PlacesRequestBudgetRepository } from './places-request-budget.repository.js';
import {
    RECOMMENDED_PLACE_CATEGORIES,
} from './places-categories.js';

import { normalizePlaces } from './places.mapper.js';
import { deduplicateRoutePlaces } from './places-quality.js';
import type {
    GeoapifyPlacesResponse,
    PlacesSearchRequest,
    PlaceRecommendation,
} from './places.types.js';

@Injectable()
export class PlacesService {
    private readonly apiUrl =
        'https://api.geoapify.com/v2/places';

    private readonly categories =
        RECOMMENDED_PLACE_CATEGORIES;

    private readonly resultLimit = 20;
    private readonly timeoutMs = 10000;
    private readonly maxRadiusMeters = 50000;
    private readonly requestIntervalMs = 250;
    private readonly maxQueuedRequests = 8;
    private readonly requestBudget: PlacesRequestBudget;

    private nextRequestAt = 0;
    private queuedRequests = 0;

    private requestGate: Promise<void> = Promise.resolve();

    private readonly inFlight = new Map<
        string,
        Promise<GeoapifyPlacesResponse>
    >();

    constructor(
        private readonly configService: ConfigService,
        requestBudgetRepository: PlacesRequestBudgetRepository,
    ) {
        this.requestBudget = new PlacesRequestBudget(
            requestBudgetRepository,
        );
    }

    async searchNearby(
        payload: PlacesSearchRequest,
        offset: number = 0,
    ): Promise<GeoapifyPlacesResponse> {
        this.validateRequest(payload);

        if (!Number.isSafeInteger(offset) || offset < 0) {
            throw new BadRequestException(
                'Offset must be a non-negative integer.',
            );
        }

        const apiKey = this.configService
            .get<string>('GEOAPIFY_API_KEY')
            ?.trim();

        if (!apiKey) {
            throw new ServiceUnavailableException(
                'Geoapify API key is not configured on the server.',
            );
        }

        const {
            latitude,
            longitude,
            radiusMeters,
        } = payload;

        const requestKey =
            `${latitude}:${longitude}:${radiusMeters}:${offset}`;

        const existingRequest =
            this.inFlight.get(requestKey);

        if (existingRequest) {
            return existingRequest;
        }

        const request = this.fetchNearby(
            {
                latitude,
                longitude,
                radiusMeters,
            },
            apiKey,
            offset,
        );

        this.inFlight.set(requestKey, request);

        try {
            return await request;
        } finally {
            this.inFlight.delete(requestKey);
        }
    }

    async searchNearbyNormalized(
        payload: PlacesSearchRequest,
    ): Promise<PlaceRecommendation[]> {
        const response = await this.searchNearby(payload);

        return deduplicateRoutePlaces(
            normalizePlaces(response),
        );
    }

    async getPlaceDetails(
        id: string,
    ): Promise<(PlaceRecommendation & { descriptionSourceUrl?: string | null; descriptionLanguage?: string | null; descriptionLicense?: string | null; descriptionLicenseUrl?: string | null; mediaLocationHint?: string }) | null> {
        if (!/^[a-zA-Z0-9_-]{1,512}$/.test(id)) {
            throw new BadRequestException(
                'Invalid Geoapify place ID.',
            );
        }

        const apiKey = this.configService
            .get<string>('GEOAPIFY_API_KEY')
            ?.trim();

        if (!apiKey) {
            throw new ServiceUnavailableException(
                'Geoapify API key is not configured on the server.',
            );
        }

        const url = new URL(
            'https://api.geoapify.com/v2/place-details',
        );

        url.searchParams.set('id', id);
        url.searchParams.set('features', 'details');
        url.searchParams.set('lang', 'tr');
        url.searchParams.set('apiKey', apiKey);

        const response = await this.fetchGeoapify(url);

        const features = response.features.filter(feature => {
            const item = feature as {
                properties?: {
                    feature_type?: unknown;
                };
            } | null;

            return item?.properties?.feature_type === 'details';
        });

        const places = normalizePlaces({
            type: 'FeatureCollection',
            features,
        });

        if (places.length !== 1) return null;
        const place = places[0];
        if (this.configService.get<string>('PLACES_EXTRA_MEDIA') === 'true' && features.length === 1) {
            const description = osmDescription(features[0]);
            const mediaLocationHint = geoapifyMediaLocation(features[0]);
            return { ...place, ...(description ?? {}), ...(mediaLocationHint ? { mediaLocationHint } : {}) };
        }
        return place;
    }

    private async fetchNearby(
        payload: PlacesSearchRequest,
        apiKey: string,
        offset: number,
    ): Promise<GeoapifyPlacesResponse> {
        const {
            latitude,
            longitude,
            radiusMeters,
        } = payload;

        const url = new URL(this.apiUrl);

        url.searchParams.set(
            'categories',
            this.categories.join(','),
        );

        url.searchParams.set(
            'filter',
            `circle:${longitude},${latitude},${radiusMeters}`,
        );

        url.searchParams.set(
            'limit',
            String(this.resultLimit),
        );

        url.searchParams.set('offset', String(offset));
        url.searchParams.set('lang', 'tr');
        url.searchParams.set('apiKey', apiKey);

        return this.fetchGeoapify(url);
    }

    private async fetchGeoapify(
        url: URL,
    ): Promise<GeoapifyPlacesResponse> {
        await this.waitForRequestSlot();

        if (!(await this.requestBudget.tryConsume())) {
            throw new ServiceUnavailableException(
                'Daily places API request budget reached.',
            );
        }

        const signal = AbortSignal.timeout(
            this.timeoutMs,
        );

        let response: Response;

        try {
            response = await fetch(url.toString(), {
                method: 'GET',
                headers: {
                    Accept: 'application/json',
                },
                signal,
            });
        } catch {
            if (signal.aborted) {
                throw new GatewayTimeoutException(
                    'Geoapify API request timed out.',
                );
            }

            throw new BadGatewayException(
                'Unable to reach Geoapify Places API.',
            );
        }

        if (response.status === 429) {
            throw new ServiceUnavailableException(
                'Geoapify API rate limit reached.',
            );
        }

        if (!response.ok) {
            throw new BadGatewayException(
                `Geoapify API returned HTTP ${response.status}.`,
            );
        }

        let rawData: unknown;

        try {
            rawData = await response.json();
        } catch {
            if (signal.aborted) {
                throw new GatewayTimeoutException(
                    'Geoapify API response timed out.',
                );
            }

            throw new BadGatewayException(
                'Geoapify API returned invalid JSON.',
            );
        }

        return this.validateResponse(rawData);
    }

    private async waitForRequestSlot(): Promise<void> {
        if (this.queuedRequests >= this.maxQueuedRequests) {
            throw new ServiceUnavailableException(
                'Too many pending places requests.',
            );
        }

        this.queuedRequests++;

        const turn = this.requestGate.then(async () => {
            const delay = Math.max(
                0,
                this.nextRequestAt - performance.now(),
            );

            if (delay > 0) {
                await new Promise<void>((resolve) =>
                    setTimeout(resolve, Math.ceil(delay)),
                );
            }

            this.nextRequestAt =
                performance.now() + this.requestIntervalMs;
        });

        this.requestGate = turn.catch(() => { });

        try {
            await turn;
        } finally {
            this.queuedRequests--;
        }
    }

    private validateRequest(
        payload: PlacesSearchRequest,
    ): void {
        if (!payload || typeof payload !== 'object') {
            throw new BadRequestException(
                'Request body is required.',
            );
        }

        const {
            latitude,
            longitude,
            radiusMeters,
        } = payload;

        if (
            typeof latitude !== 'number' ||
            !Number.isFinite(latitude) ||
            latitude < -90 ||
            latitude > 90
        ) {
            throw new BadRequestException(
                'Latitude must be between -90 and 90.',
            );
        }

        if (
            typeof longitude !== 'number' ||
            !Number.isFinite(longitude) ||
            longitude < -180 ||
            longitude > 180
        ) {
            throw new BadRequestException(
                'Longitude must be between -180 and 180.',
            );
        }

        if (
            typeof radiusMeters !== 'number' ||
            !Number.isInteger(radiusMeters) ||
            radiusMeters <= 0 ||
            radiusMeters > this.maxRadiusMeters
        ) {
            throw new BadRequestException(
                'Radius must be an integer between 1 and 50000 meters.',
            );
        }
    }

    private validateResponse(
        rawData: unknown,
    ): GeoapifyPlacesResponse {
        if (
            !rawData ||
            typeof rawData !== 'object' ||
            Array.isArray(rawData)
        ) {
            throw new BadGatewayException(
                'Unexpected Geoapify response format.',
            );
        }

        const data = rawData as Record<string, unknown>;

        if (
            data.type !== 'FeatureCollection' ||
            !Array.isArray(data.features)
        ) {
            throw new BadGatewayException(
                'Geoapify response is missing valid place data.',
            );
        }

        return {
            ...data,
            type: 'FeatureCollection',
            features: data.features,
        };
    }
}
