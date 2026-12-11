import { BadRequestException } from '@nestjs/common';

import type {
    PlaceMediaInput,
} from './places.types.js';

function readReference(
    value: unknown,
    field: string,
): string | null {
    if (value === undefined || value === null) {
        return null;
    }

    if (typeof value !== 'string') {
        throw new BadRequestException(
            `${field} must be a string or null.`,
        );
    }

    const reference = value.trim();

    if (
        reference.length > 512 ||
        /[\u0000-\u001f\u007f|]/.test(reference)
    ) {
        throw new BadRequestException(
            `Invalid ${field} reference.`,
        );
    }

    return reference || null;
}

function validateMediaReferences(
    payload: unknown,
): PlaceMediaInput {
    if (
        !payload ||
        typeof payload !== 'object' ||
        Array.isArray(payload)
    ) {
        throw new BadRequestException(
            'Invalid place media request.',
        );
    }

    const body = payload as Record<string, unknown>;

    return {
        wikipedia: readReference(
            body.wikipedia,
            'wikipedia',
        ),

        wikidata: readReference(
            body.wikidata,
            'wikidata',
        ),

        wikimediaCommons: readReference(
            body.wikimediaCommons,
            'wikimediaCommons',
        ),

        description: null,
        photoUrl: null,

        descriptionSourceUrl: null,
        descriptionLicense: null,
        descriptionLicenseUrl: null,
        descriptionLanguage: null,

        photoAuthor: null,
        photoLicense: null,
        photoLicenseUrl: null,
        photoSourceUrl: null,
    };
}

export function validatePlaceMediaRequest(
  payload: unknown,
): PlaceMediaInput {
  const result = validateMediaReferences(payload);

  const data = payload as Record<string, unknown>;

  const id = readReference(data.id, 'id');

  if (id !== null) {
    if (!/^[a-zA-Z0-9_-]{1,512}$/.test(id)) {
      throw new BadRequestException(
        'Invalid Geoapify place ID.',
      );
    }

    result.id = id;
  }

  const { name, latitude, longitude } = data;

  if (
    name == null &&
    latitude == null &&
    longitude == null
  ) {
    return result;
  }

  if (
    typeof name !== 'string' ||
    !name.trim() ||
    name.length > 512 ||
    /[\u0000-\u001f\u007f|]/.test(name)
  ) {
    throw new BadRequestException(
      'Invalid place name.',
    );
  }

  if (
    typeof latitude !== 'number' ||
    !Number.isFinite(latitude) ||
    latitude < -90 ||
    latitude > 90 ||
    typeof longitude !== 'number' ||
    !Number.isFinite(longitude) ||
    longitude < -180 ||
    longitude > 180
  ) {
    throw new BadRequestException(
      'Invalid place coordinates.',
    );
  }

  return {
    ...result,
    name: name.trim(),
    latitude,
    longitude,
  };
}
