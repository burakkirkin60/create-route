# Places Discovery and Media Integration

- **Jira:** SCRUM-50, SCRUM-51, SCRUM-52 (parent story SCRUM-97)
- **Owner:** Dev4
- **Status:** Implemented and locally tested (Pending shared application integration)
- **Date:** 2026-12-06
- **Last updated:** 2026-12-07

## Context

Create Route discovers historic and tourist attractions along or near a calculated driving route in Türkiye. The places feature provides normalized recommendations, geographical coordinates, category filtering, distance-based ordering, and available descriptions and photographs.

The implementation follows the provider selection documented in [Places Service Selection](places-service-selection.md).

The places discovery algorithm supports dynamically generated route geometries without requiring predefined city pairs or manually maintained attraction lists.

## Tasks

| Jira | Responsibility | Status |
| --- | --- | --- |
| SCRUM-49 | Places API research and provider recommendation | Research completed; approval pending |
| SCRUM-50 | Geoapify API integration | Implemented and locally tested |
| SCRUM-51 | Route-based places discovery | Implemented and locally tested |
| SCRUM-52 | Place normalization and media enrichment | Implemented and locally tested; media optimization pending |
| SCRUM-97 | Integrated historic and tourist places feature | Shared application integration pending |

## Architecture

Place discovery:

    Flutter -> NestJS -> Geoapify Places API

Primary media enrichment:

    Flutter -> NestJS -> Wikipedia / Wikidata / Wikimedia Commons

Conditional place reference enrichment:

    NestJS -> Geoapify Place Details API

Additional photograph fallback:

    NestJS -> Openverse API -> Flickr photographs

Geoapify Places API provides geographical place discovery, category information, place identifiers, coordinates, and available addresses.

Geoapify Place Details API is used conditionally to supplement missing external media references.

Wikipedia provides available place descriptions. Wikidata provides structured references, descriptions, and image identifiers. Wikimedia Commons provides available photographs and associated licensing information.

Openverse provides an additional photograph search mechanism when expanded media enrichment is enabled and primary sources do not return a suitable photograph.

Map visualization and route calculation remain the responsibility of the existing Mapbox implementations.

The places feature uses the existing MySQL connection and an `api_usage` table for persistent provider request budgets.

The table is created automatically during module initialization using `CREATE TABLE IF NOT EXISTS`. The database user must have the required CREATE, INSERT, and UPDATE permissions.

The composite primary key consists of `provider` and `usage_date`. Budget consumption uses an atomic conditional UPDATE to prevent concurrent requests from exceeding the internal daily request limit.

No additional database dependency or migration framework is required.

## Environment variables

Configure the following variables in `apps/api/.env`:

    GEOAPIFY_API_KEY=YOUR_GEOAPIFY_API_KEY
    WIKIMEDIA_CONTACT=YOUR_PROJECT_CONTACT
    PLACES_EXTRA_MEDIA=false

| Variable | Description | Required |
| --- | --- | --- |
| `GEOAPIFY_API_KEY` | Authorized Geoapify Places API key | Yes |
| `WIKIMEDIA_CONTACT` | Application contact information used for Wikimedia API requests | Yes, for Wikimedia enrichment |
| `PLACES_EXTRA_MEDIA` | Enables additional media discovery and fallback searches | No |

`WIKIMEDIA_CONTACT` is contact information, not an API key or password.

`PLACES_EXTRA_MEDIA` controls the expanded media enrichment implementation.

- `false`: Uses the primary media enrichment and standard fallback mechanisms.
- `true`: Enables additional coordinate-based searches, alternative name searches, expanded license metadata handling, supplementary descriptions, and Openverse photograph retrieval.

Expanded media enrichment is disabled by default unless explicitly enabled.

The expanded search is currently optional because live testing demonstrated only a limited increase in media availability and a significant increase in sequential test duration.

Each developer may use an individual Geoapify API key for local development. A shared project key may also be configured through the team's approved secret-management process.

The tracked `apps/api/.env.example` file documents the primary provider configuration placeholders without real credentials.

Do not commit real `.env` files, API keys, personal contact details, or database passwords.

The Flutter application does not require a Geoapify API key. Existing Mapbox configuration remains unchanged.

Follow [Secrets Management](../engineering/secrets-management.md) for shared credential handling.

## Local setup

1. Complete the existing backend and database setup.
2. Configure `apps/api/.env` using the tracked example file.
3. Supply an authorized Geoapify API key and Wikimedia contact address.
4. Configure the optional `PLACES_EXTRA_MEDIA` setting if expanded media searches are required.
5. Install backend dependencies and start the NestJS application.
6. Install Flutter dependencies and configure the existing Mapbox public access token.
7. Configure the mobile application to communicate with the running backend.

Each developer should use their own local database credentials or the team-approved deployment configuration.

The places feature does not require sharing individual developers' MySQL passwords.

### Backend startup

From the repository root:

    cd apps/api
    npm install
    npm run start:dev

On Windows PowerShell environments where script execution restrictions prevent the use of `npm`, use `npm.cmd`:

    npm.cmd install
    npm.cmd run start:dev

Expanded media enrichment can also be enabled for the current PowerShell session:

    $env:PLACES_EXTRA_MEDIA = 'true'
    npm.cmd run start:dev

To use the standard media enrichment implementation:

    $env:PLACES_EXTRA_MEDIA = 'false'
    npm.cmd run start:dev

The backend must be restarted after changing its media configuration.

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
- Duplicate detection using identifiers, external references, normalized names, and geographical proximity.
- Distance-based recommendation ordering.
- Historical and touristic category filtering.
- Five-minute in-memory route cache.
- Request throttling and a persistent daily budget of 2,500 Geoapify requests.
- Atomic MySQL budget consumption to prevent concurrent internal budget overruns.
- Fail-closed behavior with HTTP 503 when the budget database is unavailable.
- Antimeridian-aware route sampling and distance calculations.
- Request timeouts and provider error handling.
- Partial result and coverage reporting.

The search algorithm does not depend on predefined city pairs or hard-coded attraction lists.

Distance from the route is used for geographical filtering and recommendation ordering. It must not be interpreted as additional driving distance or travel duration.

Actual detour calculations remain the responsibility of Dev3.

### Provider request budget

The internal Geoapify request budget is persisted in the existing MySQL database.

| Configuration | Value |
| --- | --- |
| Database table | `api_usage` |
| Budget period | UTC calendar day |
| Daily internal request limit | 2,500 requests |
| Budget consumption | Atomic conditional UPDATE |
| Database unavailable | Requests blocked |
| Daily budget exhausted | Requests blocked |

The internal request budget is separate from Geoapify's credit-based usage quota.

A request may consume different amounts of provider credits depending on the endpoint, requested features, and returned results. The internal request limit does not guarantee that the provider's actual credit balance remains available.

Multiple application instances must use the same database to share the persistent internal request budget.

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

An optional Geoapify place identifier may also be supplied through the `id` field when available.

The endpoint retrieves available media information using Wikipedia, Wikidata, and Wikimedia Commons.

Geoapify Place Details may be queried when the available place references are insufficient and a valid provider identifier is supplied.

Additional media discovery is performed when `PLACES_EXTRA_MEDIA=true` and required media information remains unavailable.

The endpoint validates incoming place information and external references before performing provider requests.

Client-supplied photograph URLs, descriptions, and licensing claims must not be treated as verified external media.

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

### Primary media enrichment

The primary media enrichment implementation uses the following mechanisms:

- Direct Wikipedia article references.
- Wikipedia description and image reference retrieval.
- Wikidata entity references.
- Wikidata image and Wikimedia Commons category properties.
- Direct Wikimedia Commons photograph references.
- Wikimedia Commons category and subcategory searches.
- Wikipedia coordinate-based and name-based searches.
- Wikidata name and coordinate matching.
- Wikimedia Commons nearby photograph searches.
- Photograph source, format, author, and license validation.

Existing valid place information is preserved during media enrichment.

When a provider does not return suitable media information, the implementation may continue with another available enrichment mechanism.

### Conditional place details enrichment

Geoapify Place Details API may provide additional external references when the initial place discovery response does not contain sufficient media information.

The available references may include:

- Wikipedia article references.
- Wikidata entity identifiers.
- Wikimedia Commons file or category references.
- Additional location information.
- Source description metadata when available.

Returned details must correspond to the requested geographical place.

Place Details requests are subject to the same Geoapify provider request-budget controls as place discovery requests.

The details endpoint is a supplementary enrichment mechanism rather than a required request for every recommendation.

### Expanded media enrichment

When `PLACES_EXTRA_MEDIA=true`, additional searches are performed for missing media fields.

The expanded implementation includes:

- Turkish and English search variants.
- Alternative place name matching.
- Extended Wikipedia and Wikidata coordinate matching.
- Expanded Wikimedia Commons nearby photograph searches.
- Additional photograph candidate validation.
- Recovery of missing license URLs when the underlying license is explicitly identifiable.
- Verified Wikidata description retrieval.
- Supplementary source descriptions when available and appropriately licensed.
- Openverse / Flickr photograph fallback.

| Search mechanism | Standard search | Expanded search |
| --- | --- | --- |
| Wikimedia Commons nearby photograph search | Up to 150 meters | Additional search up to 300 meters |
| Wikipedia and Wikidata geographical matching | Up to 500 meters | Additional matching up to 1,000 meters |
| Alternative name searches | Supported | Additional Turkish and English variants |
| Photograph license validation | Standard metadata validation | Additional verified metadata recovery |
| Independent photograph provider | Not used | Openverse / Flickr |
| Supplementary descriptions | Standard enrichment | Additional verified source descriptions |

The expanded coordinate limits are candidate search and matching boundaries. They do not permit accepting arbitrary photographs of unrelated nearby places.

Place identity checks remain necessary before returning a photograph or description.

Previously retrieved valid media is preserved. Expanded searches only attempt to complete missing information.

### Openverse photograph fallback

The expanded media implementation uses the Openverse image API as an additional photograph source.

Endpoint:

`GET https://api.openverse.org/v1/images/`

Openverse searches use place names, alternative names, and available location information to retrieve photograph candidates from Flickr.

Returned candidates are evaluated according to:

- Place name relevance.
- Available geographical or locality evidence.
- Photograph title and source information.
- Supported photograph formats and trusted source URLs.
- Applicable license information.
- Required author or attribution metadata.

Photographs are rejected when place identity or usage rights cannot be sufficiently verified.

Openverse is a supplementary media provider, not a replacement for Geoapify place discovery or Wikimedia Commons enrichment.

### Media diagnostics

The backend records detailed media discovery diagnostics to assist troubleshooting and provider evaluation.

Recorded information includes:

- Provider request attempts.
- Successful provider responses.
- HTTP and API-level failures.
- Request timeouts.
- Rate-limit and request-queue restrictions.
- Name matching failures.
- Coordinate matching failures.
- Missing or unsupported licensing metadata.
- Invalid or unsupported photograph candidates.
- Missing final photographs and descriptions.

Media diagnostics are emitted through backend logging, including the `place_media_diagnostics` event.

External provider failures do not necessarily result in an unsuccessful HTTP response from `/places/media`.

A valid backend response may contain unavailable media fields when supplementary provider requests fail or do not return suitable information.

The absence of backend endpoint errors must not be interpreted as proof that every external provider request succeeded.

## Attribution and licensing

- Preserve Geoapify and underlying OpenStreetMap attribution.
- Preserve Wikipedia description sources, language information, and applicable licensing metadata.
- Preserve Wikimedia Commons photograph authors, sources, and licenses.
- Preserve Openverse photograph attribution and original source information when applicable.
- Display required attribution information when presenting enriched media.
- Validate photograph source URLs and applicable usage rights.
- Do not use photographs without the required supported licensing information.
- Display appropriate fallback content when media is unavailable.

Supported photograph licenses include CC BY, CC BY-SA, CC0, and verified public domain information. Explicitly supported additional licenses may also be accepted by the implementation.

The expanded media implementation may recover a missing license URL when the license is explicitly identifiable and the available metadata is consistent.

Unknown usage rights, conflicting licensing metadata, and missing required attribution information remain grounds for rejecting photograph candidates.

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

The Flutter application communicates with the internal NestJS API rather than requesting place data directly from external providers.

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

### Media presentation

The mobile application should display the available photograph and description together with their required source attribution.

Missing media must not prevent the user from viewing or selecting an otherwise valid place recommendation.

When a photograph is unavailable, the application displays appropriate fallback imagery or placeholder content.

When a description is unavailable, the application may display an appropriate unavailable-information message rather than generating unverified historical information.

The expanded backend media implementation does not require a separate external provider API key in Flutter.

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

1. **Dev1 (`recommendation panel`):** Integrates normalized recommendations, category filtering, and available media into the final bottom panel.
2. **Dev2 (`map`):** Integrates recommended place markers and associated map interactions.
3. **Dev3 (`routes`):** Provides calculated route geometry through `RouteResult.geometryPoints` and calculates additional driving distance and duration for selected waypoints.
4. **Dev4 (`places`):** Discovers, validates, normalizes, filters, sorts, and enriches nearby places.
5. **Dev5 (`application integration`):** Coordinates shared state, backend configuration, service lifecycle, and application-wide integration.

Existing city selection, map, routing, and navigation implementations must be preserved unless changes are agreed with the responsible developers.

## Test results

Local validation was performed on 2026-12-06 and 2026-12-07.

### Backend validation

| Validation | Result |
| --- | --- |
| Backend build | Successful |
| Existing backend automated tests | 244 passed, 0 failed |
| Additional media regression tests | 22 passed, 0 failed |
| MySQL table initialization | Successful |
| MySQL concurrent budget consumption | 2 allowed, 8 blocked |
| Budget persistence across database connections | Verified |
| Antimeridian regression tests | 5 passed, 0 failed |
| Route geometry validation | Verified |
| Category filtering | Verified |
| Duplicate detection | Verified |
| Provider error handling | Verified |
| Media enrichment | Verified with partial coverage |
| Photograph attribution | Verified |
| Missing-media fallback | Verified |
| Media diagnostics | Implemented |
| Existing valid media preservation | Verified in the evaluated live comparison |

The existing backend test suite and additional media regression suite passed separately on 2026-12-07.

The antimeridian regression tests are reported separately for feature-level visibility and must not be added to the backend suite total without confirming test membership.

### Flutter validation

The following mobile validation results were recorded on 2026-12-06.

| Validation | Result |
| --- | --- |
| Dev4 Flutter service tests | 3 passed, 0 failed |
| Full Flutter project test suite | 76 passed, 0 failed |
| Flutter analysis | No errors; informational diagnostics remain |
| Android debug APK build | Successful |
| Android emulator backend connection | Successful |
| Standalone places preview | Successful |
| Photograph attribution | Verified |
| Missing-media fallback | Verified |

The three Dev4 Flutter service tests are included in the full Flutter project test suite. They must not be counted twice.

The subsequent expanded media changes were limited to the backend. A new complete Flutter and Android validation was not performed as part of the 2026-12-07 media comparison.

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

These results demonstrate dynamic place discovery for the evaluated routes but do not establish exhaustive geographical coverage.

### Android media validation

| Place | Description | Photograph |
| --- | --- | --- |
| Ankara Kalesi | Available | Available |
| Ankara Resim ve Heykel Müzesi | Available | Available |
| Aziz Klemens Kilisesi | Available | Fallback placeholder |

The mobile validation was performed using a standalone preview of the Dev4 feature.

It verified communication between Flutter and the NestJS backend, place discovery, available media, attribution, and fallback behavior.

It did not verify the complete shared application navigation and map integration.

### Expanded media validation

Additional live media validation was performed on 2026-12-07 using the same 20 raw place records from Konya.

Three implementations were evaluated:

- Standard media enrichment with diagnostic logging.
- Initial additional media search.
- Combined expanded media search with supplementary photograph and description sources.

| Measurement | Standard enrichment | Initial additional search | Combined expanded search |
| --- | ---: | ---: | ---: |
| Tested place records | 20 | 20 | 20 |
| Photographs available | 10 | 10 | 11 |
| Descriptions available | 9 | 9 | 10 |
| Photograph availability | 50% | 50% | 55% |
| Description availability | 45% | 45% | 50% |
| Backend endpoint request errors | 0 | 0 | 0 |
| Existing results lost | — | 0 | 0 |
| Sequential test duration | 137.40 seconds | 180.66 seconds | 384.36 seconds |

The evaluated records included duplicate place entries. The percentages represent record-level media availability rather than unique attraction coverage.

The combined expanded implementation returned one additional photograph and one additional description without losing existing results.

### Observed media improvements

| Place | Previous result | Updated result |
| --- | --- | --- |
| Karatay Müzesi | Photograph available; description unavailable | Photograph and description available |
| İstiklal Harbi Şehitliği ve Müzesi | Photograph and description unavailable | Photograph available; description unavailable |

The expanded implementation did not resolve all missing media results.

Examples of records for which photographs remained unavailable include:

- Konya İl Eğitim Tarihi Müzesi.
- Panorama Konya Müzesi.
- Dar'ül Mülk Müze ve Sergi Salonu.
- Mahmudiye Medresesi.
- Sahib-i Ata Müzesi.
- Konya Velespit Müzesi.
- Dervish Brothers Center.

### Media performance evaluation

The combined expanded media search increased the sequential test duration from 137.40 seconds to 384.36 seconds.

The measured duration was approximately 2.8 times the standard enrichment test duration.

These measurements represent sequential requests for 20 place records. They do not represent the loading time of a single mobile recommendation or a complete application performance benchmark.

Additional external provider requests, sequential request processing, provider throttling, matching requirements, and fallback searches may contribute to the increased duration.

The precise contribution of each factor has not been established for every evaluated place.

The expanded implementation remains optional through `PLACES_EXTRA_MEDIA`.

Further media coverage and performance optimization is required before recommending expanded searches as the default production behavior.

The observed results do not establish that missing photographs or descriptions are caused exclusively by free-tier usage restrictions.

## Known limitations

- External provider coverage is not exhaustive.
- Photographs and descriptions are not available for every place.
- Media availability depends on external source coverage, place identity matching, provider accessibility, and applicable licensing conditions.
- Duplicate detection is heuristic and cannot guarantee the identification of every duplicate record.
- Route coverage depends on sampling, pagination, provider availability, and request limits.
- Route proximity does not represent additional driving distance or duration.
- The route cache is stored in memory.
- Media API response caches are not persistent across backend restarts.
- The Geoapify request budget is persisted in MySQL.
- API instances must share the same database to share the internal request budget.
- The application uses UTC days for its internal request budget.
- Shared provider keys may consume a common usage quota.
- Provider pricing and usage limits may change.
- Expanded media enrichment increases the number of external provider requests.
- Expanded media enrichment demonstrated limited coverage improvements and significant additional sequential processing time.
- Successful automated tests do not guarantee complete external media availability.
- A successful backend HTTP response does not guarantee that every supplementary provider request succeeded.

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

The Android debug APK build was successful on 2026-12-06.

Any future Mapbox or Flutter dependency upgrade must be coordinated with the responsible developers.

## Remaining integration requirements

- Verify live integration with Dev3's route calculation endpoint.
- Connect the final recommendation panel with Dev1.
- Connect recommendation markers and interactions with Dev2.
- Coordinate shared application state and service lifecycle with Dev5.
- Evaluate expanded media enrichment performance and coverage.
- Determine the appropriate default media enrichment configuration.
- Verify clean repository setup.
- Verify GitHub Actions.
- Complete end-to-end testing of the shared application.
- Obtain the required team and Product Owner acceptance.

The Dev4 place discovery, provider integration, normalized models, and media enrichment mechanisms have been implemented and locally tested.

The current implementation retrieves available descriptions and photographs while preserving valid recommendations when media is missing.

Expanded media enrichment has been validated locally but requires further performance and coverage optimization.

The shared SCRUM-97 feature must not be considered fully integrated until the remaining integration requirements have been verified.

## References

- [Places Service Selection](places-service-selection.md)
- [Map Service Selection](map-service-selection.md)
- [Routing Service Selection](routing-service-selection.md)
- [Project Structure and Naming](project-structure.md)
- [Secrets Management](../engineering/secrets-management.md)
- [Geoapify Places API Documentation](https://apidocs.geoapify.com/docs/places/)
- [Geoapify Place Details API Documentation](https://apidocs.geoapify.com/docs/places/place-details/)
- [Geoapify Pricing & Free Tier Limits](https://www.geoapify.com/pricing/)
- [OpenStreetMap Copyright and License](https://www.openstreetmap.org/copyright)
- [MediaWiki API Documentation](https://www.mediawiki.org/wiki/API:Main_page)
- [MediaWiki PageImages API](https://www.mediawiki.org/wiki/API:Pageimages)
- [MediaWiki Imageinfo API](https://www.mediawiki.org/wiki/API:Imageinfo)
- [Wikidata Data Access](https://www.wikidata.org/wiki/Wikidata:Data_access)
- [Wikimedia Commons Content Reuse](https://commons.wikimedia.org/wiki/Commons:Reusing_content_outside_Wikimedia)
- [Openverse API Documentation](https://api.openverse.org/v1/)