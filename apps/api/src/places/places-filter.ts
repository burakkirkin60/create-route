import { BadRequestException } from '@nestjs/common';

export type PlaceCategoryFilter =
    | 'all'
    | 'historical'
    | 'touristic';

export function readPlaceCategoryFilter(
    payload: unknown,
): PlaceCategoryFilter {
    if (
        !payload ||
        typeof payload !== 'object' ||
        Array.isArray(payload)
    ) {
        throw new BadRequestException(
            'Invalid request body.',
        );
    }

    const category = (
        payload as Record<string, unknown>
    ).category;

    if (category === undefined) {
        return 'all';
    }

    if (
        category === 'all' ||
        category === 'historical' ||
        category === 'touristic'
    ) {
        return category;
    }

    throw new BadRequestException(
        'Invalid place category.',
    );
}

export function filterPlacesByCategory<
    T extends { category: string },
>(
    places: T[],
    category: PlaceCategoryFilter,
): T[] {
    if (category === 'all') {
        return places;
    }

    return places.filter(
        place => place.category === category,
    );
}
