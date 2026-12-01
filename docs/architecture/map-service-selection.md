# Map Service Selection

- **Jira:** SCRUM-27 (parent story SCRUM-26)
- **Owner:** Dev2
- **Status:** Proposed — awaiting Product Owner approval
- **Date:** 2026-12-01

## Context

Create Route needs an in-app map that shows the route between two cities in Türkiye, lets the user zoom and pan, draws the route as a polyline, and marks historic and tourist places along the route. This document compares candidate map services and proposes one for the Flutter mobile client (`apps/mobile`).

## Requirements

1. Works with Flutter on Android and iOS through a maintained package.
2. Interactive map: zoom, pan, and programmatic camera control (fit the origin and destination cities on screen).
3. Polyline drawing for the route and marker support for places.
4. Good road and place coverage for Türkiye.
5. Compatible with the coordinates returned by Dev3's route calculation service.
6. Free or low cost at student-project scale, with predictable limits.
7. API keys can be kept out of the GitHub repository.

## Options compared

| Criteria | Google Maps | Mapbox | OpenStreetMap-based |
| --- | --- | --- | --- |
| Flutter package | `google_maps_flutter` (maintained by the Flutter team) | `mapbox_maps_flutter` (official Mapbox package) | `flutter_map` (community package) |
| Zoom / pan / camera control | Yes | Yes | Yes |
| Polyline and markers | Yes | Yes | Yes |
| Türkiye map data | Very strong road and place coverage | Good (OpenStreetMap-based data) | Varies by region; community-maintained |
| Map display cost | Maps SDK mobile usage is unlimited and free | Billed by monthly active users (MAU) after a free tier | Data is free; tiles need a provider (see below) |
| Account / key | Google Cloud project, billing account, and API key required | Mapbox account and access token required | No key for public OSM tiles; a key for third-party tile providers |
| Related services | Places API (points of interest) and Routes API in the same platform | Search and Directions APIs available | Separate services needed (e.g. Nominatim, OSRM) |
| Main risk | Places/Routes requests are billed after monthly free caps | Costs grow with active users; separate account to manage | The public OSM tile server forbids heavy use without permission and blocks badly identified apps |

### Notes

- **Google Maps:** Google states that mobile usage of the Maps SDK for Android is unlimited. Other services are billed per SKU, and each Essentials SKU has a monthly free usage cap (10,000 requests at the time of writing). Budget alerts and quotas can be set in the Google Cloud console.
- **Mapbox:** Mobile Maps SDK apps are billed by monthly active users; the free tier and per-MAU price are listed on the Mapbox pricing page.
- **OpenStreetMap:** OSM data is free, but the public tile server is not intended for app traffic. A production app must use a paid tile host or self-hosted tiles, which adds a second vendor and cost.

## Recommendation

**Google Maps with `google_maps_flutter`.**

- Map display on mobile has no per-load cost, which removes the main cost risk for this project.
- Strongest map and place data for Türkiye, which matters for showing historic and tourist places along routes.
- Polyline, markers, and camera bounds are supported out of the box.
- If Dev3 also uses Google (Routes API) and the places feature uses the Places API, all location services share one account, one key-management approach, and one coordinate format.

**Fallback:** `flutter_map` with a third-party OSM tile provider, if the team cannot open a Google Cloud billing account.

## Cost and usage controls

- Enable only the APIs the app needs (Maps SDK for Android, Maps SDK for iOS; Places/Routes only if the team uses them).
- Set a budget alert and daily quotas in the Google Cloud console.
- Places and Routes calls should be made sparingly (for example, once per created route) to stay within free caps.

## API key management

- Never commit API keys. Store the Android key in `apps/mobile/android/local.properties` (already ignored by `.gitignore`) and inject it into the Android manifest at build time.
- Restrict the Android key to the app's application ID and SHA-1 certificate fingerprint, and restrict the iOS key to the bundle identifier.
- Restrict each key to the specific APIs it needs.
- Share keys through the team's approved secret store, as described in `docs/engineering/secrets-management.md`.
- Setup steps will be documented in `apps/mobile/README.md` as part of SCRUM-28.

## Dependencies and open questions

1. **Application ID:** The Android application ID and iOS bundle identifier must be agreed before the native folders are generated and before keys can be restricted.
2. **Routing provider (Dev3):** Confirm which service calculates routes so its coordinates and polyline format match the map.
3. **City coordinates:** `turkey_cities.dart` (Dev1) lists city names only. The map needs latitude/longitude for each city; decide whether they come from a static list or a geocoding/routing service.
4. **Package versions (Dev5):** Agree on package versions and shared architecture before adding the SDK.

## Decision

| Item | Value |
| --- | --- |
| Selected service | _Pending Product Owner approval_ |
| Approved by | |
| Approval date | |

## References

- [Maps SDK for Android usage and billing](https://developers.google.com/maps/documentation/android-sdk/usage-and-billing)
- [Google Maps Platform pricing categories](https://developers.google.com/maps/billing-and-pricing/pricing-categories)
- [Mapbox Maps SDK for Flutter pricing](https://docs.mapbox.com/flutter/maps/guides/pricing/)
- [OpenStreetMap tile usage policy](https://operations.osmfoundation.org/policies/tiles/)
- [flutter_map: using OpenStreetMap tiles directly](https://docs.fleaflet.dev/tile-servers/using-openstreetmap-direct)
