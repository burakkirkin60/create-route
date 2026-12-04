# Routing Service Selection

- **Jira:** SCRUM-39 (parent story SCRUM-38)
- **Owner:** Dev3
- **Status:** Proposed (Pending Product Owner Approval)
- **Date:** 2026-12-03

## Context

Create Route calculates the shortest/fastest driving route between a user-selected origin and destination city in Türkiye, reports total distance and estimated travel duration, and supports adding historic and tourist places as intermediate waypoints. This document compares candidate routing APIs and proposes the routing provider for the NestJS backend (`apps/api`) and Flutter mobile client (`apps/mobile`).

## Requirements

1. Accurate intercity road network coverage across all 81 provinces of Türkiye.
2. Calculates driving distance (meters) and estimated travel duration (seconds).
3. Accepts geographic coordinates (`latitude`, `longitude`) for origin, destination, and multiple intermediate waypoints (for tourist stops in SCRUM-43).
4. Returns detailed route geometry (GeoJSON `LineString` or encoded polyline) compatible with Dev2's Mapbox map layer (`GeoPoint` / `[longitude, latitude]`).
5. Predictable free-tier limits without upfront payment card requirements for a student project.
6. Supports server-side execution via NestJS (`apps/api`) so credentials remain isolated from the mobile client per `docs/engineering/secrets-management.md`.

## Options compared

| Criteria | Mapbox Directions API | Google Routes API | OpenRouteService (ORS) |
| --- | --- | --- | --- |
| Türkiye road coverage | Strong (OpenStreetMap + Mapbox telemetry updates) | Very strong (commercial road and traffic graph) | Good (OpenStreetMap-based data) |
| Shortest / fastest routing | Yes (`mapbox/driving` and `mapbox/driving-traffic` profiles) | Yes (`DRIVE` travel mode with routing preferences) | Yes (`driving-car` profile with `fastest` / `shortest`) |
| Waypoint support | Up to 25 coordinates per request (`origin;waypoint1;...;destination`) | Up to 25 intermediate waypoints per request | Up to 50 waypoints on standard public API |
| Response format | JSON with `routes[0].distance` (m), `routes[0].duration` (s), and `geometries=geojson` (`[lng, lat]`) | JSON with `distanceMeters`, `duration`, and encoded `polyline` | GeoJSON / JSON with `summary.distance` (m), `summary.duration` (s), and coordinates |
| Map ecosystem compatibility | Native match with Dev2's `mapbox_maps_flutter` (`[lng, lat]` order) | Requires coordinate order conversion and separate billing account | Compatible `[lng, lat]` GeoJSON, but separate vendor and rate limits |
| Free tier & billing setup | 100,000 free Directions requests/month; demo/free tier works without a payment card | $200/month credit, but requires an active Cloud billing account and prepayment setup | 2,000 requests/day (40 requests/minute) free tier with API key |
| Main risk | Free cap must be monitored during automated integration tests | Upfront billing/prepayment barrier prevented account activation | Lower per-minute rate limit (40 req/min) and occasional public server latency |

### Notes

- **Mapbox Directions API:** Returns standard SI units (`distance` in meters, `duration` in seconds) and native GeoJSON `LineString` coordinates in `[longitude, latitude]` order when queried with `geometries=geojson&overview=full`. Verified against the Antalya (`36.8969, 30.7133`) – Ankara (`39.9334, 32.8597`) corridor (~480–540 km intercity highway network depending on D650/D695 corridor).
- **Google Routes API:** Offers strong routing accuracy, but the team already encountered an upfront prepayment requirement during Google Cloud billing setup (documented in `docs/architecture/map-service-selection.md`).
- **OpenRouteService:** Viable open-source fallback, but introduces a second external vendor alongside Mapbox and stricter per-minute throttling.

## Recommendation

**Mapbox Directions API (`mapbox/driving` profile) invoked through the NestJS backend (`apps/api`).**

- **Single Ecosystem:** Aligns directly with Dev2's `mapbox_maps_flutter` selection, sharing the same Mapbox account, coordinate order (`[longitude, latitude]`), and road geometry conventions.
- **Zero Upfront Cost:** Works within Mapbox's 100,000 monthly free Directions API requests without a payment card.
- **Waypoint Readiness:** Supports ordered multi-point coordinate lists in a single GET request (`/{lng1},{lat1};{lng2},{lat2}`), directly enabling SCRUM-43 (adding tourist places along the route).

**Fallback:** OpenRouteService (`driving-car`) if Mapbox free-tier quota is ever exhausted.

## Cost and usage controls

- Cache or reuse calculated route responses in client state (coordinated with Dev5 in SCRUM-59) so identical city pairs are not re-queried unnecessarily.
- Trigger route calculation only when the user explicitly submits valid, distinct origin and destination cities via `CitySelectionScreen`.
- Monitor monthly request counts in the Mapbox dashboard to stay well below the 100,000 requests/month free tier.

## API key management

- The Mapbox access token used for backend Directions API requests is stored exclusively in `apps/api/.env` (`MAPBOX_ACCESS_TOKEN`), which is ignored by Git.
- `apps/api/.env.example` documents the `MAPBOX_ACCESS_TOKEN=` placeholder without real credentials.
- The Flutter mobile app (`apps/mobile`) calls the internal NestJS endpoint (`POST /routes/calculate`) and never embeds or transmits the server routing token directly.

## Dependencies and integration contract

1. **Dev1 (`city_selection`):** Supplies `RouteCitySelection(startCity, destinationCity)` validated against `turkeyCities`.
2. **Dev2 (`map`):** Provides `cityCoordinates` (`Map<String, GeoPoint>`) and consumes the parsed `List<GeoPoint>` polyline returned by Dev3.
3. **Dev5 (`state management`):** Coordinates passing the `RouteResult` (distance in meters, duration in seconds, geometry points) between `CitySelectionScreen`, `MapScreen`, and the Info Bar (Dev1).

## Decision

| Item | Value |
| --- | --- |
| Selected service | Mapbox Directions API (`mapbox/driving`) |
| Approved by | Burak Kirkin (Product Owner) — *Pending confirmation* |
| Approval date | 2026-12-03 |

## References

- [Mapbox Directions API Documentation](https://docs.mapbox.com/api/navigation/directions/)
- [Mapbox Pricing & Free Tier Limits](https://www.mapbox.com/pricing)
- [Google Routes API Documentation](https://developers.google.com/maps/documentation/routes)
- [OpenRouteService Directions API Documentation](https://openrouteservice.org/dev/#/api-docs/v2/directions)