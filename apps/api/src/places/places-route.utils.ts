import type {
  RouteCoordinate,
  RouteSearchPoint,
} from './places.types.js';

const EARTH_RADIUS_METERS = 6371000;

function toRadians(degrees: number): number {
  return degrees * Math.PI / 180;
}
function normalizeLongitude(longitude: number): number {
  if (longitude >= -180 && longitude <= 180) {
    return longitude;
  }

  return ((longitude + 180) % 360 + 360) % 360 - 180;
}
export function haversineDistanceMeters(
  first: RouteCoordinate,
  second: RouteCoordinate,
): number {
  const [longitude1, latitude1] = first;
  const [longitude2, latitude2] = second;

  const latitudeDifference = toRadians(
    latitude2 - latitude1,
  );

  const longitudeDifference = toRadians(
    longitude2 - longitude1,
  );

  const lat1 = toRadians(latitude1);
  const lat2 = toRadians(latitude2);

  const a =
    Math.sin(latitudeDifference / 2) ** 2 +
    Math.cos(lat1) *
    Math.cos(lat2) *
    Math.sin(longitudeDifference / 2) ** 2;

  const boundedA = Math.min(1, Math.max(0, a));

  const c = 2 * Math.atan2(
    Math.sqrt(boundedA),
    Math.sqrt(1 - boundedA),
  );

  return EARTH_RADIUS_METERS * c;
}

export function calculateRouteLengthMeters(
  coordinates: RouteCoordinate[],
): number {
  let totalDistance = 0;

  for (let i = 1; i < coordinates.length; i++) {
    totalDistance += haversineDistanceMeters(
      coordinates[i - 1],
      coordinates[i],
    );
  }

  return totalDistance;
}




export function sampleRoutePoints(
  coordinates: RouteCoordinate[],
  intervalMeters = 10000,
  maxPoints = 120,
): RouteSearchPoint[] {
  if (
    !Number.isFinite(intervalMeters) ||
    intervalMeters <= 0
  ) {
    throw new RangeError(
      'Sampling interval must be positive.',
    );
  }

  if (
    !Number.isInteger(maxPoints) ||
    maxPoints < 3
  ) {
    throw new RangeError(
      'Maximum point count must be at least 3.',
    );
  }

  if (coordinates.length === 0) {
    return [];
  }

  const segmentLengths = coordinates
    .slice(1)
    .map((coordinate, index) =>
      haversineDistanceMeters(
        coordinates[index],
        coordinate,
      ),
    );

  const totalLength = segmentLengths.reduce(
    (total, distance) => total + distance,
    0,
  );

  const first = coordinates[0];

  const points: RouteSearchPoint[] = [
    {
      longitude: first[0],
      latitude: first[1],
      distanceFromStartMeters: 0,
    },
  ];

  if (totalLength === 0) {
    return points;
  }

  const intervalCount = Math.min(
    maxPoints - 1,
    Math.max(
      2,
      Math.ceil(totalLength / intervalMeters),
    ),
  );

  const actualInterval =
    totalLength / intervalCount;

  let segmentIndex = 0;
  let coveredDistance = 0;

  for (let i = 1; i < intervalCount; i++) {
    const targetDistance = i * actualInterval;

    while (
      segmentIndex < segmentLengths.length - 1 &&
      (
        segmentLengths[segmentIndex] === 0 ||
        coveredDistance +
        segmentLengths[segmentIndex] <
        targetDistance
      )
    ) {
      coveredDistance +=
        segmentLengths[segmentIndex];

      segmentIndex++;
    }

    const segmentLength =
      segmentLengths[segmentIndex];

    const ratio = segmentLength > 0
      ? Math.min(
        1,
        Math.max(
          0,
          (targetDistance - coveredDistance) /
          segmentLength,
        ),
      )
      : 0;

    const start = coordinates[segmentIndex];
    const end = coordinates[segmentIndex + 1];

    const longitude = normalizeLongitude(
      start[0] +
      normalizeLongitude(end[0] - start[0]) * ratio,
    );
    const latitude =
      start[1] + (end[1] - start[1]) * ratio;

    points.push({
      latitude,
      longitude,
      distanceFromStartMeters: targetDistance,
    });
  }

  const last =
    coordinates[coordinates.length - 1];

  points.push({
    longitude: last[0],
    latitude: last[1],
    distanceFromStartMeters: totalLength,
  });

  return points;
}

export function calculateDistanceToRoute(
  point: RouteCoordinate,
  coordinates: RouteCoordinate[],
): {
  distanceFromRouteMeters: number;
  distanceFromStartMeters: number;
} {
  if (coordinates.length === 0) {
    throw new RangeError(
      'Route coordinates are required.',
    );
  }

  let minimumDistance =
    haversineDistanceMeters(point, coordinates[0]);

  let nearestDistanceFromStart = 0;
  let coveredDistance = 0;

  for (let i = 1; i < coordinates.length; i++) {
    const start = coordinates[i - 1];
    const end = coordinates[i];

    const segmentLength =
      haversineDistanceMeters(start, end);

    if (segmentLength === 0) {
      continue;
    }

    const referenceLatitude = toRadians(
      (start[1] + end[1]) / 2,
    );

    const longitudeScale =
      Math.cos(referenceLatitude);

    const segmentLongitudeDifference =
      normalizeLongitude(end[0] - start[0]);

    const segmentX =
      toRadians(segmentLongitudeDifference) *
      longitudeScale *
      EARTH_RADIUS_METERS;

    const segmentY =
      toRadians(end[1] - start[1]) *
      EARTH_RADIUS_METERS;

    const midpointLongitude =
      start[0] + segmentLongitudeDifference / 2;

    const pointLongitudeDifference =
      segmentLongitudeDifference / 2 +
      normalizeLongitude(point[0] - midpointLongitude);

    const pointX =
      toRadians(pointLongitudeDifference) *
      longitudeScale *
      EARTH_RADIUS_METERS;
    const pointY =
      toRadians(point[1] - start[1]) *
      EARTH_RADIUS_METERS;
    const squaredLength =
      segmentX ** 2 + segmentY ** 2;

    const projection = squaredLength > 0
      ? Math.max(
        0,
        Math.min(
          1,
          (
            pointX * segmentX +
            pointY * segmentY
          ) / squaredLength,
        ),
      )
      : 0;

    const nearestPoint: RouteCoordinate = [
      normalizeLongitude(
        start[0] + segmentLongitudeDifference * projection,
      ),
      start[1] + (end[1] - start[1]) * projection,
    ];

    const distance = haversineDistanceMeters(
      point,
      nearestPoint,
    );

    if (distance < minimumDistance) {
      minimumDistance = distance;

      nearestDistanceFromStart =
        coveredDistance +
        segmentLength * projection;
    }

    coveredDistance += segmentLength;
  }

  return {
    distanceFromRouteMeters: minimumDistance,
    distanceFromStartMeters: nearestDistanceFromStart,
  };
}
