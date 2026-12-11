/// <reference types="node" />

import 'reflect-metadata';
import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import { PlacesController } from './places.controller.js';
import type { PlaceMediaInput } from './places.types.js';

function createController(latitude = 37.87) {
  const placesService = {
    async getPlaceDetails() {
      return {
        name: 'Test Museum',
        latitude,
        longitude: 32.50,
        wikipedia: 'tr:Test Museum',
        wikidata: 'Q902957',
        wikimediaCommons: null,
      };
    },
  };

  const enrichmentService = {
    async enrich(request: PlaceMediaInput) {
      return request;
    },
  };

  return new PlacesController(
    placesService as unknown as ConstructorParameters<typeof PlacesController>[0],
    {} as ConstructorParameters<typeof PlacesController>[1],
    enrichmentService as unknown as ConstructorParameters<typeof PlacesController>[2],
  );
}

test('Completes missing media references from place details', async () => {
  const controller = createController();

  const result = await controller.getPlaceMedia({
    id: 'test-place',
    name: 'Test Museum',
    latitude: 37.87,
    longitude: 32.50,
  });

  assert.equal(result.wikidata, 'Q902957');
  assert.equal(result.wikipedia, 'tr:Test Museum');
});

test('Rejects media references from distant place details', async () => {
  const controller = createController(41.0);

  const result = await controller.getPlaceMedia({
    id: 'test-place',
    name: 'Test Museum',
    latitude: 37.87,
    longitude: 32.50,
  });

  assert.equal(result.wikidata, null);
  assert.equal(result.wikipedia, null);
});
