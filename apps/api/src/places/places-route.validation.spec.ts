/// <reference types="node" />

import { strict as assert } from 'node:assert';
import { test } from 'node:test';
import { BadRequestException } from '@nestjs/common';

import {
  validateRoutePlacesRequest,
} from './places-route.validation.js';

const validGeometry = {
  type: 'LineString',
  coordinates: [
    [30.7133, 36.8969],
    [32.8597, 39.9334],
  ],
};

test('Accepts valid route geometry and default radius', () => {
  const result = validateRoutePlacesRequest({
    geometry: validGeometry,
  });

  assert.equal(result.radiusMeters, 5000);

  assert.deepEqual(
    result.geometry,
    validGeometry,
  );
});

test('Accepts a custom search radius', () => {
  const result = validateRoutePlacesRequest({
    geometry: validGeometry,
    radiusMeters: 10000,
  });

  assert.equal(result.radiusMeters, 10000);
});

test('Rejects missing or invalid request bodies', () => {
  for (const payload of [
    null,
    undefined,
    [],
    {},
    'invalid',
  ]) {
    assert.throws(
      () => validateRoutePlacesRequest(payload),
      BadRequestException,
    );
  }
});

test('Rejects invalid route geometry', () => {
  const invalidGeometries = [
    {
      type: 'Point',
      coordinates: [30, 39],
    },
    {
      type: 'LineString',
      coordinates: [],
    },
    {
      type: 'LineString',
      coordinates: [[30, 39]],
    },
  ];

  for (const geometry of invalidGeometries) {
    assert.throws(
      () => validateRoutePlacesRequest({ geometry }),
      BadRequestException,
    );
  }
});

test('Rejects invalid route coordinates', () => {
  const invalidCoordinates = [
    [200, 39],
    [30, 100],
    [NaN, 39],
    [30, Infinity],
    ['30', 39],
    [30],
    null,
  ];

  for (const coordinate of invalidCoordinates) {
    assert.throws(
      () => validateRoutePlacesRequest({
        geometry: {
          type: 'LineString',
          coordinates: [
            [30, 39],
            coordinate,
          ],
        },
      }),
      BadRequestException,
    );
  }
});

test('Rejects routes with zero length', () => {
  assert.throws(
    () => validateRoutePlacesRequest({
      geometry: {
        type: 'LineString',
        coordinates: [
          [30, 39],
          [30, 39],
        ],
      },
    }),
    BadRequestException,
  );
});

test('Rejects invalid search radiuses', () => {
  for (const radiusMeters of [
    0,
    -100,
    999,
    20001,
    1500.5,
    NaN,
    '5000',
    null,
  ]) {
    assert.throws(
      () => validateRoutePlacesRequest({
        geometry: validGeometry,
        radiusMeters,
      }),
      BadRequestException,
    );
  }
});
