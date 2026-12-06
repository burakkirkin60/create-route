# Places Discovery and Media Integration

- **Jira:** SCRUM-50, SCRUM-51, SCRUM-52 (parent story SCRUM-97)
- **Owner:** Dev4
- **Status:** Implemented and locally tested (Pending shared application integration)
- **Date:** 2026-12-06

## Context

Create Route discovers historic and tourist attractions along a calculated driving route in Türkiye. The places feature provides normalized recommendations, geographical coordinates, category filtering, distance-based ordering, and available descriptions and photographs.

The implementation follows the provider selection documented in [Places Service Selection](places-service-selection.md).

## Tasks

| Jira | Responsibility | Status |
| --- | --- | --- |
| SCRUM-49 | Places API research and provider recommendation | Research completed; approval pending |
| SCRUM-50 | Geoapify API integration | Implemented and locally tested |
| SCRUM-51 | Route-based places discovery | Implemented and locally tested |
| SCRUM-52 | Place normalization and media enrichment | Implemented and locally tested |
| SCRUM-97 | Integrated historic and tourist places feature | Shared application integration pending |

## Architecture

Place discovery:

    Flutter -> NestJS -> Geoapify Places API

Media enrichment:

    Flutter -> NestJS -> Wikipedia / Wikidata / Wikimedia Commons

Map visualization and route calculation remain the responsibility of the existing Mapbox implementations.

The places feature uses the existing MySQL connection and an `api_usage` table for persistent provider request budgets.

The table is created automatically during module initialization using `CREATE TABLE IF NOT EXISTS`. The database user must have the required CREATE, INSERT, and UPDATE permissions.

The composite primary key consists of `provider` and `usage_date`. Budget consumption uses an atomic conditional UPDATE to prevent the daily request limit from being exceeded.

No additional database dependency or migration framework is required.

## Environment variables

Configure the following variables in `apps/api/.env`:

    GEOAPIFY_API_KEY=YOUR_GEOAPIFY_API_KEY
    WIKIMEDIA_CONTACT=YOUR_PROJECT_CONTACT

- **GEOAPIFY_API_KEY:** An authorized Geoapify Places API key.
- **WIKIMEDIA_CONTACT:** An appropriate application contact address used when communicating with Wikimedia services. This is not an API key or password.

Each developer may use an individual Geoapify API key for local development. A shared project key may also be configured through the team's approved secret-management process.

The tracked `apps/api/.env.example` file contains configuration placeholders without real credentials.

Do not commit real `.env` files, API keys, personal contact details, or database passwords.

The Flutter application does not require a Geoapify API key. Existing Mapbox configuration remains unchanged.

Follow [Secrets Management](../engineering/secrets-management.md) for shared credential handling.

## Local setup

1. Complete the existing backend and database setup.
2. Configure `apps/api/.env` using the tracked example file.
3. Supply an authorized Geoapify API key and Wikimedia contact address.
4. Install backend dependencies and start the NestJS application.
5. Install Flutter dependencies and configure the existing Mapbox public access token.
6. Configure the mobile application to communicate with the running backend.

Each developer should use their own local database credentials or the team-approved deployment configuration.

The places feature does not require sharing individual developers' MySQL passwords.

## Route-based places endpoint

**POST `/places/along-route`**

Example request:

    {
      "geometry": {
        "type": "LineString",
        "coordinates": [
          [32.8597, 39.9334],
          [33.5064, 39.8468]
        ]
      },
      "radiusMeters": 5000,
      "category": "all"
    }

GeoJSON coordinates use `[longitude, latitude]` order.

The simplified coordinates above demonstrate the request format. Actual application requests must include the complete calculated route geometry supplied by Dev3.

### Supported categories

| Value | Description |
| --- | --- |
| `all` | Historic and tourist places |
| `historical` | Historic places |
| `touristic` | Tourist attractions |

Supported search radius: 1,000–20,000 meters.

Default search radius: 5,000 meters.

### Response fields

| Field | Description |
| --- | --- |
| `places` | Normalized place recommendations |
| `routeLengthMeters` | Calculated route geometry length |
| `radiusMeters` | Requested route corridor radius |
| `searchedPointCount` | Number of processed search points |
| `successfulSearchCount` | Number of successful point searches |
| `failedSearchCount` | Number of failed point searches |
| `coverageComplete` | Whether the planned search completed without detected coverage limitations |
| `plannedSearchPointCount` | Number of planned search points |
| `pageRequestCount` | Number of provider page requests |
| `failedPageCount` | Number of failed page requests |
| `pageLimitReachedCount` | Number of searches affected by pagination limits |
| `searchRadiusMeters` | Provider search radius used during route sampling |
| `radiusLimited` | Whether provider search radius constraints affected coverage |
| `stoppedEarly` | Whether processing stopped before the planned searches were completed |

The response may contain valid recommendations even when some provider requests fail.

`coverageComplete` describes the planned search execution. It does not guarantee that every attraction along the route exists in the provider dataset.

A successful search with no places must be distinguishable from a failed or incomplete search.

## Normalized place model

Each route recommendation contains the following fields when available:

| Field | Description |
| --- | --- |
| `id` | Unique place identifier |
| `name` | Place name |
| `latitude` | Geographical latitude |
| `longitude` | Geographical longitude |
| `category` | Historical or touristic classification |
| `categories` | Original provider categories |
| `address` | Available address information |
| `description` | Available place description |
| `photoUrl` | Available photograph URL |
| `wikipedia` | Wikipedia article reference |
| `wikidata` | Wikidata entity reference |
| `wikimediaCommons` | Wikimedia Commons reference |
| `distanceFromRouteMeters` | Geographical distance from the route |
| `distanceFromStartMeters` | Approximate position along the route |
| `attribution` | Place data attribution |
| `sourceLicense` | Available source license information |
| `sourceUrl` | Available source URL |

Media enrichment provides additional description and photograph licensing metadata.

Optional information may be null. Missing optional information must not invalidate an otherwise valid place recommendation.

## Route search features

- Route geometry and coordinate validation.
- Dynamic distance-based route sampling.
- 25 selected provider categories.
- Bounded pagination and concurrency.
- Geographical corridor filtering.
- Duplicate detection using identifiers, references, names, and geographical proximity.
- Distance-based recommendation ordering.
- Historical and touristic category filtering.
- Five-minute in-memory route cache.
- Request throttling and a persistent daily budget of 2,500 Geoapify requests.
- Atomic MySQL budget consumption to prevent concurrent quota overruns.
- Fail-closed behavior with HTTP 503 when the budget database is unavailable.
- Antimeridian-aware route sampling and distance calculations.
- Request timeouts and provider error handling.
- Partial result and coverage reporting.

The search algorithm does not depend on predefined city pairs or hard-coded attraction lists.

Distance from the route is used for geographical filtering and recommendation ordering. It must not be interpreted as additional driving distance or travel duration.

Actual detour calculations remain the responsibility of Dev3.

## Media endpoint

**POST `/places/media`**

Example request:

    {
      "name": "Ankara Kalesi",
      "latitude": 39.9414931,
      "longitude": 32.865427,
      "wikipedia": "tr:Ankara Kalesi",
      "wikidata": "Q206225",
      "wikimediaCommons": null
    }

The endpoint retrieves available media information using Wikipedia, Wikidata, and Wikimedia Commons.

### Media response fields

| Field | Description |
| --- | --- |
| `description` | Available place description |
| `descriptionSourceUrl` | Description source URL |
| `descriptionLicense` | Description license |
| `descriptionLicenseUrl` | Description license URL |
| `descriptionLanguage` | Description language |
| `photoUrl` | Available photograph URL |
| `photoAuthor` | Photograph author or attribution |
| `photoLicense` | Photograph license |
| `photoLicenseUrl` | Photograph license URL |
| `photoSourceUrl` | Photograph source URL |

Media fields are nullable or optional when information is unavailable.

Descriptions and photographs are not guaranteed for every place.

Media is retrieved on demand rather than requesting information for all recommendations simultaneously.

## Attribution and licensing

- Preserve Geoapify and underlying OpenStreetMap attribution.
- Preserve Wikipedia description sources and applicable licensing information.
- Preserve Wikimedia Commons photograph authors, sources, and licenses.
- Display attribution information when presenting enriched media.
- Do not use images without the required supported licensing information.
- Display appropriate fallback content when media is unavailable.

External data and media must be used according to the applicable provider terms and content licenses.

## Mobile integration

The mobile implementation is located in:

`apps/mobile/lib/features/places/`

| File | Responsibility |
| --- | --- |
| `place_models.dart` | Normalized place and media models |
| `places_service.dart` | Backend communication and JSON processing |
| `places_panel.dart` | Standalone recommendation and media detail components |

### Service integration

`PlacesService.fetchForRoute(RouteResult route)` converts Dev3's route geometry into GeoJSON format and requests place recommendations from the backend.

The service accepts a backend base URL and supports configurable search radius and category parameters.

The route result must contain the actual calculated geometry.

### Recommendation panel

The provided `PlacesPanel` receives a `RouteResult` and a `PlacesService`.

Example:

    PlacesPanel(
      route: routeResult,
      service: placesService,
    )

The parent widget must provide bounded layout constraints and manage the service lifecycle.

Dev1 may integrate this component into the final recommendation panel or consume the normalized models and service through the agreed application architecture.

The standalone component does not replace Dev1's existing screen or navigation implementation.

### Map integration

Dev2 can consume the recommendation identifiers, names, latitudes, and longitudes to create map markers.

GeoJSON and Mapbox positions use longitude before latitude.

The final marker lifecycle and map interaction behavior must be coordinated with Dev2 and Dev5.

### Backend address

When the NestJS backend runs on the host computer, the Android emulator uses:

    http://10.0.2.2:3000

Local desktop environments may use:

    http://127.0.0.1:3000

The backend address must match the actual development or deployment environment.

A physical Android device requires a reachable backend address.

## Dependencies and integration contract

1. **Dev1 (recommendation panel):** Integrates normalized recommendations, category filtering, and available media into the final bottom panel.
2. **Dev2 (`map`):** Integrates recommended place markers and associated map interactions.
3. **Dev3 (`routes`):** Provides calculated route geometry through `RouteResult.geometryPoints` and calculates additional driving distance and duration for selected waypoints.
4. **Dev4 (`places`):** Discovers, validates, normalizes, filters, sorts, and enriches nearby places.
5. **Dev5 (application integration):** Coordinates shared state, backend configuration, service lifecycle, and application-wide integration.

Existing city selection, map, routing, and navigation implementations must be preserved unless changes are agreed with the responsible developers.

## Test results

Local validation performed on 2026-12-06:

| Validation | Result |
| --- | --- |
| Backend build | Successful |
| Dev4 backend automated tests | 208 passed, 0 failed |
| MySQL table initialization | Successful |
| MySQL concurrent budget consumption | 2 allowed, 8 blocked |
| Budget persistence across database connections | Verified |
| Antimeridian regression tests | 5 passed, 0 failed |
| Dev4 Flutter service tests | 3 passed, 0 failed |
| Full Flutter project test suite | 76 passed, 0 failed |
| Flutter analysis | No errors; informational diagnostics remain |
| Android debug APK build | Successful |
| Android emulator backend connection | Successful |
| Standalone places preview | Successful |
| Category filtering | Verified |
| Duplicate detection | Verified |
| Media enrichment | Verified |
| Photograph attribution | Verified |
| Missing-media fallback | Verified |

The three Dev4 Flutter service tests are included in the full Flutter project test suite. They must not be counted twice.

### Real route validation

Actual Mapbox Directions route geometries were used to test the backend place discovery feature.

| Route | Places returned |
| --- | ---: |
| Antalya – Ankara | 149 |
| Ankara – Eskişehir | 113 |
| Ankara – Kırıkkale | 67 |

The reported counts were observed before the final duplicate-detection refinement.

Results may vary depending on provider data, route geometry, search radius, and filtering rules.

An observed duplicate museum recommendation was corrected and verified through additional automated tests and Android testing.

### Android media validation

| Place | Description | Photograph |
| --- | --- | --- |
| Ankara Kalesi | Available | Available |
| Ankara Resim ve Heykel Müzesi | Available | Available |
| Aziz Klemens Kilisesi | Available | Fallback placeholder |

The mobile validation was performed using a standalone preview of the Dev4 feature.

It verified communication between Flutter and the NestJS backend, place discovery, available media, attribution, and fallback behavior.

It did not verify the complete shared application navigation and map integration.

## Known limitations

- External provider coverage is not exhaustive.
- Photographs and descriptions are not available for every place.
- Duplicate detection is heuristic and cannot guarantee the identification of every duplicate record.
- Route coverage depends on sampling, pagination, provider availability, and request limits.
- Route proximity does not represent additional driving distance or duration.
- The route cache is stored in memory.
- The Geoapify request budget is persisted in MySQL.
- API instances must share the same database to share the request budget.
- The application uses UTC days for its internal request budget.
- Shared provider keys may consume a common usage quota.
- Provider pricing and usage limits may change.

### Routing connectivity

A local Node.js connectivity issue was observed when requesting Mapbox Directions through Dev3's routing endpoint.

The Dev4 places feature was independently validated using actual Mapbox Directions geometries obtained outside that endpoint.

Dev3's routing implementation was not modified.

Live integration with the routing endpoint remains pending.

### Android map rendering

A local Mapbox rendering issue was observed on Dev4's Android emulator.

The issue was reproduced in an isolated Mapbox test that did not use the places discovery feature.

The root cause has not been confirmed.

The standalone places preview successfully displayed recommendations and available media despite this separate map rendering issue.

### Build compatibility

The existing Mapbox Flutter package emits a Kotlin Gradle Plugin compatibility warning.

The Android debug APK build was successful.

Any future Mapbox or Flutter dependency upgrade must be coordinated with the responsible developers.

## Remaining integration requirements

- Verify live integration with Dev3's route calculation endpoint.
- Connect the final recommendation panel with Dev1.
- Connect recommendation markers and interactions with Dev2.
- Coordinate shared application state and service lifecycle with Dev5.
- Verify clean repository setup.
- Verify GitHub Actions.
- Complete end-to-end testing of the shared application.
- Obtain the required team and Product Owner acceptance.

The Dev4 implementation has been completed and locally tested. The shared SCRUM-97 feature must not be considered fully integrated until the remaining requirements have been verified.

## References

- [Places Service Selection](places-service-selection.md)
- [Map Service Selection](map-service-selection.md)
- [Routing Service Selection](routing-service-selection.md)
- [Project Structure and Naming](project-structure.md)
- [Secrets Management](../engineering/secrets-management.md)
- [Geoapify Places API](https://apidocs.geoapify.com/docs/places/)
- [Geoapify pricing](https://www.geoapify.com/pricing/)
- [OpenStreetMap copyright and license](https://www.openstreetmap.org/copyright)
- [MediaWiki API](https://www.mediawiki.org/wiki/API:Main_page)
- [MediaWiki Imageinfo API](https://www.mediawiki.org/wiki/API:Imageinfo)
- [Wikidata data access](https://www.wikidata.org/wiki/Wikidata:Data_access)
- [Wikimedia Commons content reuse](https://commons.wikimedia.org/wiki/Commons:Reusing_content_outside_Wikimedia)
