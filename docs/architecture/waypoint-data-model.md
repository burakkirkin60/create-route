# Waypoint Data Model & Coordinate Ordering Specification (SCRUM-44)

## 1. Overview

This specification defines the intermediate stop (`Waypoint`) and ordered route plan (`RouteWaypointPlan`) data structures used to insert a tourist or historical place between an origin city (`A`) and a destination city (`B`) in **Create Route**.

## 2. Data Model Fields

### `Waypoint` (`apps/mobile/lib/features/routing/waypoint_models.dart`)

| Field | Type | Required | Description |
| :--- | :--- | :--- | :--- |
| `id` | `String` | Yes | Unique place identifier matching `PlaceRecommendation.id` (from Dev4). |
| `name` | `String` | Yes | Display name of the tourist/historical place. |
| `latitude` | `double` | Yes | WGS84 latitude in degrees (`[-90.0, 90.0]`). |
| `longitude` | `double` | Yes | WGS84 longitude in degrees (`[-180.0, 180.0]`). |
| `visitDurationMinutes` | `int?` | No | Optional sightseeing time spent at the location; strictly isolated from driving duration. |

### `RouteWaypointPlan` (`apps/mobile/lib/features/routing/waypoint_models.dart`)

| Field / Getter | Type | Description |
| :--- | :--- | :--- |
| `originCity` | `String` | Starting city name (`A`). |
| `destinationCity` | `String` | Target city name (`B`). |
| `origin` | `GeoPoint` | Starting coordinate `(latitude, longitude)`. |
| `destination` | `GeoPoint` | Target coordinate `(latitude, longitude)`. |
| `waypoints` | `List<Waypoint>` | Immutable list of intermediate stops (`maxSupportedWaypointsV1 = 1`). |
| `orderedCoordinates` | `List<GeoPoint>` | Guaranteed sequence `[origin, ...waypoints, destination]`. |

## 3. Coordinate Ordering Rules

1. **Sequence Order (`A -> Waypoint -> B`):**
   - Index `0`: Origin (`A`)
   - Index `1`: Intermediate Waypoint (`W`, when present)
   - Index `last`: Destination (`B`)
2. **Axis Convention:**
   - **Mobile Client (`GeoPoint`):** `(latitude, longitude)` order.
   - **REST API Payload (`POST /routes/calculate`):** `{ "lat": <latitude>, "lng": <longitude> }`.
   - **Mapbox Directions API (Backend Internal):** `lngA,latA;lngW,latW;lngB,latB` (`longitude,latitude` semicolon-delimited) and GeoJSON `[longitude, latitude]` pairs, converted back to `GeoPoint(latitude, longitude)` by `route_parser.dart`.

## 4. Validation & v1 Constraints

- **Coordinate Bounds:** Any `NaN`, infinite, `latitude < -90 || latitude > 90`, or `longitude < -180 || longitude > 180` value throws `WaypointValidationException` before any network request is made.
- **Single Waypoint Limit (v1):** `maxSupportedWaypointsV1 = 1`. Adding a second waypoint without calling `replaceWaypoint()` throws `WaypointValidationException`.
- **Duplicate Prevention:** Adding a waypoint with an existing `id` or identical coordinates to `origin`/`destination` is rejected.
