/// <reference types="node" />

import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import {
  haversineDistanceMeters,
  calculateRouteLengthMeters,
  sampleRoutePoints,
  calculateDistanceToRoute,
} from './places-route.utils.js';

import type {
  RouteCoordinate,
} from './places.types.js';

test('Returns zero for identical coordinates', () => {
  const point: RouteCoordinate = [
    32.8597,
    39.9334,
  ];

  assert.equal(
    haversineDistanceMeters(point, point),
    0,
  );
});

test('Calculates distance between known coordinates', () => {
  const distance = haversineDistanceMeters(
    [0, 0],
    [1, 0],
  );

  assert.ok(
    Math.abs(distance - 111195) < 10,
  );
});

test('Returns the same distance in both directions', () => {
  const first: RouteCoordinate = [
    30.7133,
    36.8969,
  ];

  const second: RouteCoordinate = [
    32.8597,
    39.9334,
  ];

  const forward = haversineDistanceMeters(
    first,
    second,
  );

  const backward = haversineDistanceMeters(
    second,
    first,
  );

  assert.equal(forward, backward);
});

test('Calculates total route length', () => {
  const coordinates: RouteCoordinate[] = [
    [0, 0],
    [1, 0],
    [2, 0],
  ];

  const distance =
    calculateRouteLengthMeters(coordinates);

  assert.ok(
    Math.abs(distance - 222390) < 20,
  );
});

test('Handles empty and repeated route coordinates', () => {
  assert.equal(
    calculateRouteLengthMeters([]),
    0,
  );

  assert.equal(
    calculateRouteLengthMeters([[0, 0]]),
    0,
  );

  assert.equal(
    calculateRouteLengthMeters([
      [0, 0],
      [0, 0],
    ]),
    0,
  );
});


test('Includes route start and destination', () => {
  const coordinates: RouteCoordinate[] = [
    [30.7133, 36.8969],
    [32.8597, 39.9334],
  ];

  const points = sampleRoutePoints(coordinates);

  const first = points[0];
  const last = points[points.length - 1];

  assert.equal(first.longitude, 30.7133);
  assert.equal(first.latitude, 36.8969);
  assert.equal(first.distanceFromStartMeters, 0);

  assert.equal(last.longitude, 32.8597);
  assert.equal(last.latitude, 39.9334);
});

test('Includes midpoint for short routes', () => {
  const coordinates: RouteCoordinate[] = [
    [32.85, 39.93],
    [32.86, 39.94],
  ];

  const points = sampleRoutePoints(coordinates);

  assert.equal(points.length, 3);

  assert.ok(
    Math.abs(points[1].longitude - 32.855) < 0.000001,
  );

  assert.ok(
    Math.abs(points[1].latitude - 39.935) < 0.000001,
  );
});

test('Samples points at regular distance intervals', () => {
  const coordinates: RouteCoordinate[] = [
    [30, 39],
    [31, 39],
    [32, 39],
  ];

  const points = sampleRoutePoints(
    coordinates,
    10000,
  );

  for (let i = 1; i < points.length; i++) {
    const interval =
      points[i].distanceFromStartMeters -
      points[i - 1].distanceFromStartMeters;

    assert.ok(interval > 0);
    assert.ok(interval <= 10000.001);
  }
});

test('Limits the number of search points', () => {
  const coordinates: RouteCoordinate[] = [
    [26, 39],
    [44, 39],
  ];

  const points = sampleRoutePoints(
    coordinates,
    10000,
    120,
  );

  assert.equal(points.length, 120);
});

test('Handles empty routes', () => {
  assert.deepEqual(
    sampleRoutePoints([]),
    [],
  );
});

test('Handles repeated coordinates', () => {
  const points = sampleRoutePoints([
    [32.85, 39.93],
    [32.85, 39.93],
    [32.85, 39.93],
  ]);

  assert.equal(points.length, 1);
  assert.equal(points[0].distanceFromStartMeters, 0);
});

test('Rejects invalid sampling intervals', () => {
  const coordinates: RouteCoordinate[] = [
    [30, 39],
    [31, 39],
  ];

  assert.throws(
    () => sampleRoutePoints(coordinates, 0),
    RangeError,
  );

  assert.throws(
    () => sampleRoutePoints(coordinates, -100),
    RangeError,
  );

  assert.throws(
    () => sampleRoutePoints(coordinates, NaN),
    RangeError,
  );
});

test('Rejects invalid maximum point counts', () => {
  const coordinates: RouteCoordinate[] = [
    [30, 39],
    [31, 39],
  ];

  assert.throws(
    () => sampleRoutePoints(coordinates, 10000, 2),
    RangeError,
  );
});




test('Returns zero distance for a point on the route', () => {
  const result = calculateDistanceToRoute(
    [0.05, 0],
    [
      [0, 0],
      [0.1, 0],
    ],
  );

  assert.ok(result.distanceFromRouteMeters < 1);

  assert.ok(
    Math.abs(result.distanceFromStartMeters - 5559.75) < 1,
  );
});

test('Calculates perpendicular distance to the route', () => {
  const result = calculateDistanceToRoute(
    [0.05, 0.01],
    [
      [0, 0],
      [0.1, 0],
    ],
  );

  assert.ok(
    Math.abs(result.distanceFromRouteMeters - 1111.95) < 1,
  );
});

test('Handles points before the route start', () => {
  const result = calculateDistanceToRoute(
    [-0.01, 0],
    [
      [0, 0],
      [0.1, 0],
    ],
  );

  assert.equal(result.distanceFromStartMeters, 0);

  assert.ok(
    Math.abs(result.distanceFromRouteMeters - 1111.95) < 1,
  );
});

test('Handles points beyond the destination', () => {
  const coordinates: RouteCoordinate[] = [
    [0, 0],
    [0.1, 0],
  ];

  const result = calculateDistanceToRoute(
    [0.11, 0],
    coordinates,
  );

  assert.ok(
    Math.abs(
      result.distanceFromStartMeters -
      calculateRouteLengthMeters(coordinates),
    ) < 1,
  );
});

test('Finds the nearest segment in a curved route', () => {
  const result = calculateDistanceToRoute(
    [0.1, 0.05],
    [
      [0, 0],
      [0.1, 0],
      [0.1, 0.1],
    ],
  );

  assert.ok(result.distanceFromRouteMeters < 1);

  assert.ok(
    Math.abs(result.distanceFromStartMeters - 16679.24) < 1,
  );
});

test('Handles repeated coordinates and rejects empty routes', () => {
  const result = calculateDistanceToRoute(
    [0.05, 0],
    [
      [0, 0],
      [0, 0],
      [0.1, 0],
    ],
  );

  assert.ok(result.distanceFromRouteMeters < 1);

  assert.throws(
    () => calculateDistanceToRoute([0, 0], []),
    RangeError,
  );
});
test('Calculates the short distance across the antimeridian', () => {
  const distance = haversineDistanceMeters(
    [179.9, 0],
    [-179.9, 0],
  );

  assert.ok(Math.abs(distance - 22239) < 10);
});

test('Samples route points across the antimeridian eastward', () => {
  const points = sampleRoutePoints([
    [179.9, 0],
    [-179.9, 0],
  ], 10000, 3);

  assert.equal(points.length, 3);

  assert.ok(
    Math.abs(Math.abs(points[1].longitude) - 180) < 0.000001,
  );
});

test('Samples route points across the antimeridian westward', () => {
  const points = sampleRoutePoints([
    [-179.9, 0],
    [179.9, 0],
  ], 10000, 3);

  assert.equal(points.length, 3);

  assert.ok(
    Math.abs(Math.abs(points[1].longitude) - 180) < 0.000001,
  );
});

test('Calculates distance to a route crossing the antimeridian', () => {
  const coordinates: RouteCoordinate[] = [
    [179.9, 0],
    [-179.9, 0],
  ];

  const result = calculateDistanceToRoute(
    [180, 0.01],
    coordinates,
  );

  assert.ok(
    Math.abs(result.distanceFromRouteMeters - 1111.95) < 1,
  );

  assert.ok(
    Math.abs(result.distanceFromStartMeters - 11119.49) < 1,
  );
});

test('Does not treat Greenwich as near an antimeridian route', () => {
  const result = calculateDistanceToRoute(
    [0, 0],
    [
      [179.9, 0],
      [-179.9, 0],
    ],
  );

  assert.ok(
    result.distanceFromRouteMeters > 19000000,
  );
});
