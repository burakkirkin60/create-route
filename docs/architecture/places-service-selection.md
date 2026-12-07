# Places Service Selection

- **Jira:** SCRUM-49 (parent story SCRUM-97)
- **Owner:** Dev4
- **Status:** Proposed (Pending Product Owner Approval)
- **Date:** 2026-12-05
- **Last updated:** 2026-12-06

## Context

Create Route needs a places service that discovers historic and tourist attractions along a driving route between two cities in Türkiye. Discovered places will be displayed in the recommendation panel and marked on the map. Users will be able to select recommended places as intermediate waypoints.

This document compares candidate places APIs and proposes a solution compatible with the existing NestJS backend (`apps/api`), Flutter mobile client (`apps/mobile`), and Mapbox infrastructure.

## Requirements

1. Support historic and tourist place searches throughout Türkiye.
2. Support coordinate-based searches with a configurable search radius.
3. Support category-based filtering for historic and tourist attractions.
4. Return unique place identifiers, names, coordinates, categories, and addresses when available.
5. Provide descriptions and photographs when available.
6. Accept route geometry returned by Dev3's routing service.
7. Be compatible with Dev2's Mapbox map implementation.
8. Provide normalized place data for the recommendation panel and waypoint routing.
9. Provide predictable free-tier limits at student-project scale.
10. Keep provider credentials outside the GitHub repository and mobile client.
11. Handle duplicate places, missing data, network failures, and empty results.
12. Preserve source attribution and applicable licensing information.

## Options compared

| Criteria | Google Places | Geoapify Places | OpenTripMap | OpenStreetMap / Overpass |
| --- | --- | --- | --- | --- |
| Türkiye coverage | Broad commercial dataset | OpenStreetMap-based coverage | Tourism-oriented open data | Community-maintained data |
| Coordinate and radius search | Yes | Yes | Yes | Yes |
| Category filtering | Place types | Hierarchical categories | Attraction kinds | OSM tags |
| Place identifier | Place ID | Place ID | XID | OSM element type and ID |
| Address information | Available | Available | Data-dependent | Data-dependent |
| Description and photos | Available for eligible places | Additional enrichment required | Data-dependent | Data-dependent |
| Response format | JSON | GeoJSON | JSON / GeoJSON | JSON / XML |
| Free tier | Monthly SKU-specific caps | 3,000 credits/day | 5,000 requests/day for non-commercial use | Public instance usage policies apply |
| Account / key | Billing account and API key | Free account and API key | Account and API key | No key required for public instances |
| Mapbox compatibility | Map display restrictions | Compatible with required attribution | Subject to licensing conditions | Compatible with ODbL obligations |
| Live testing | Not performed | Successful | Registration blocked by CAPTCHA | Partially successful |
| Main risk | Billing and usage restrictions | Missing media information | Variable coverage and account access | Public server availability |

### Notes

- **Google Places:** Provides extensive place data, category filtering, descriptions, and photographs. However, billing requirements and restrictions on displaying Places API content on non-Google maps make it unsuitable for the existing Mapbox-based implementation. Evaluation was based on documentation; live API testing was not performed.
- **Geoapify:** Provides coordinate-based searches, hierarchical categories, and structured GeoJSON responses. Live requests successfully returned historic and tourist places in multiple Turkish cities. Descriptions and direct photograph URLs are not consistently available, so additional media enrichment is required.
- **OpenTripMap:** Focuses on tourist attractions and combines information from multiple open data sources. Documentation and pricing were evaluated, but account registration was blocked by a CAPTCHA issue. Live API validation could not be performed. This does not establish that the API itself is defective.
- **OpenStreetMap / Overpass:** Provides flexible geographical queries without requiring an API key on public instances. Initial testing returned valid place records, but subsequent requests encountered HTTP errors, server-side database errors, and timeouts.
- **Wikipedia / Wikidata / Wikimedia Commons:** Suitable supplementary sources for descriptions, structured place references, photographs, and licensing metadata. Media availability depends on the underlying source coverage.

## Recommendation

**Geoapify Places API with Wikipedia, Wikidata and Wikimedia Commons enrichment, invoked through the NestJS backend (`apps/api`).**

- **Geographical search:** Supports coordinate and radius-based queries with hierarchical place categories.
- **Mapbox compatibility:** Returns geographical coordinates that can be consumed by Dev2's map implementation, subject to applicable attribution requirements.
- **Route readiness:** Supports searching around dynamically generated route points without requiring predefined city pairs.
- **Cost:** The free-tier usage limits identified during research are suitable for initial student-project development.
- **Media enrichment:** Wikipedia provides available descriptions, Wikidata provides structured references, and Wikimedia Commons provides available photographs and licensing metadata.
- **Credential security:** Provider requests are executed through the backend so the Geoapify API key remains outside the Flutter application.
- **Validation:** Successful live requests demonstrated the required geographical search capabilities in multiple Turkish cities.

The existing Mapbox Maps and Directions implementations remain unchanged.

**Potential future alternative:** OpenStreetMap / Overpass may be reconsidered if the project requires another place data provider. It is not an automatic fallback or runtime dependency of the initial implementation.

## Live API tests

Live research tests were performed using PowerShell and curl on 2026-12-05. These tests evaluate external API capabilities rather than the completed application.

All API keys shown in the example requests are placeholders.

### Test 1 — Coordinate-based place search

Request:

`GET https://api.geoapify.com/v2/places?categories=tourism.sights,tourism.attraction&filter=circle:32.8597,39.9334,10000&limit=20&lang=tr&apiKey=YOUR_API_KEY`

| Parameter | Value |
| --- | --- |
| Longitude | 32.8597 |
| Latitude | 39.9334 |
| Search radius | 10,000 meters |
| Result limit | 20 |
| Language | Turkish |

The request returned 20 records around Ankara, including 14 named places. Example results included Ankara Kalesi, Atatürk Köşkü, Zafer Kulesi, and Hürriyet Kulesi.

**Result:** Passed.

### Test 2 — Multiple locations in Türkiye

| City | Example returned places | Result |
| --- | --- | --- |
| Ankara | Ankara Kalesi, Atatürk Köşkü | Passed |
| Antalya | II. Attalos, The Martyrs monument | Passed |
| Konya | Sırçalı Medrese, Gevale Kalesi, Horozlu Han | Passed |
| Nevşehir | Karayazı Tümülüsü, Aşıklı Dağı | Passed |

The results demonstrate geographical search capabilities in different cities but do not establish complete coverage of all 81 provinces.

**Result:** Passed for the evaluated locations.

### Test 3 — Antalya–Ankara route search

A sample driving route was obtained using Geoapify Routing API for research purposes only.

Request:

`GET https://api.geoapify.com/v1/routing?waypoints=36.8969,30.7133%7C39.9334,32.8597&mode=drive&format=geojson&apiKey=YOUR_API_KEY`

The inspected geometry segment contained 4,955 coordinates. Five sample points were selected and queried using a 10 km radius and a limit of 20 results per request.

| Longitude | Latitude | Named records |
| --- | --- | ---: |
| 30.713273 | 36.896879 | 10 |
| 31.475568 | 37.201322 | 0 |
| 32.256970 | 37.885145 | 2 |
| 33.063632 | 39.077204 | 4 |
| 32.859693 | 39.933399 | 14 |
| Total | | 30 |

Returned places included Kızıkören Han, Altınapa Han, Bahadırlı Höyüğü, Çöpler Höyüğü, Bahçehisar Höyüğü, and Gökmere Höyüğü.

The total represents named records before duplicate removal. The second sample contained no named records. An empty result does not necessarily indicate an API failure.

**Result:** Passed for sampled searches.

Dynamic route sampling, corridor filtering, and duplicate removal were assigned to SCRUM-51. The application uses Mapbox route geometry rather than Geoapify Routing API.

### Test 4 — Place details

Request:

`GET https://api.geoapify.com/v2/place-details?lat=39.9414931&lon=32.865427&features=details&lang=tr&apiKey=YOUR_API_KEY`

Selected response fields:

    {
      "name": "Ankara Kalesi",
      "lat": 39.9414931,
      "lon": 32.865427,
      "wiki_and_media": {
        "wikidata": "Q206225",
        "wikipedia": "tr:Ankara Kalesi",
        "wikimedia_commons": "Category:Akkale (Ankara Castle)"
      },
      "categories": [
        "tourism",
        "tourism.sights",
        "tourism.sights.castle"
      ]
    }

The response also contained a provider-specific place identifier and address information. Wikipedia references were available, but no direct description or photograph URL was returned.

The Place Details API was evaluated during research but was not selected as a required runtime dependency.

**Result:** Passed.

### Test 5 — Description and photo retrieval

Request:

`GET https://tr.wikipedia.org/w/api.php?action=query&prop=extracts%7Cpageimages&exintro=1&explaintext=1&exsentences=2&piprop=thumbnail%7Cname&pithumbsize=500&titles=Ankara%20Kalesi&redirects=1&format=json&formatversion=2`

The response contained an introductory description, a thumbnail URL, and the image filename `Ankara_Castle.jpg`. The returned description was partially truncated and required appropriate presentation during implementation.

The image license was separately verified against the Wikimedia Commons source page.

| Field | Value |
| --- | --- |
| Image | Ankara_Castle.jpg |
| Author | Bernard Gagnon |
| Selected license | CC BY-SA 3.0 |
| License URL | https://creativecommons.org/licenses/by-sa/3.0/ |
| Source | https://commons.wikimedia.org/wiki/File:Ankara_Castle.jpg |

**Result:** Description and photograph retrieval passed. The example image license was verified through the source page.

### Test 6 — Overpass comparison

Public endpoints evaluated:

- `https://overpass-api.de/api/interpreter`
- `https://overpass.private.coffee/api/interpreter`

Example Antalya query:

    [out:json][timeout:25];
    (
      nwr["historic"]["name"](around:10000,36.896879,30.713273);
      nwr["tourism"~"museum|attraction"]["name"](around:10000,36.896879,30.713273);
    );
    out center 20;

The successful alternative endpoint response contained 20 named records after UTF-8 decoding and JSON parsing. Returned places included Antalya Oyuncak Müzesi, İki Kapılı Han, Pazar Hamamı, and Aşağı Düden Şelalesi.

Subsequent requests encountered HTTP 406 errors, a query transmission error, server-side database errors, and a 60-second timeout. One server error was returned as HTML with HTTP 200 status.

| Criterion | Geoapify | Overpass |
| --- | --- | --- |
| Antalya named records | 10 | 20 |
| Five-point route search | Successful | Incomplete |
| Observed availability | Consistent | Intermittent |

Different category filters and result selection methods prevent a direct comparison of overall provider coverage.

**Result:** Partial success. Geoapify demonstrated more consistent availability during the evaluated requests.

### Test 7 — OpenTripMap registration

OpenTripMap documentation and pricing information were evaluated. Account registration was attempted, but the CAPTCHA could not be completed. An API key was not obtained, so live requests were not performed.

**Result:** Live validation blocked by account registration.

## Cost and usage controls

The following pricing and usage limits reflect the research conducted on 2026-12-05. Provider plans and conditions may change.

- Geoapify Free: 3,000 credits/day, up to 5 requests/second, no payment card required.
- Places API: 1 credit per 20 returned places, subject to minimum request charges.
- Basic Place Details requests require 1 credit; additional features may consume more credits.
- Geoapify API 10: 10,000 credits/day, $59/month when billed monthly.
- OpenTripMap Free: 5,000 requests/day for non-commercial use.
- Google Places: SKU-based billing with applicable monthly free usage caps.
- Public Overpass endpoints: no subscription required, but shared infrastructure restrictions apply.
- Limit route sampling, pagination, and concurrent provider requests.
- Cache repeated route searches and remove duplicate places before media enrichment.
- Retrieve descriptions and photographs on demand rather than requesting media for every recommendation simultaneously.
- Apply request timeouts, rate-limit handling, and bounded request execution.
- Monitor API usage, especially if multiple developers share the same provider key.

The project will initially use the free plan. No paid subscription will be activated without team approval.

## API key management

- The Geoapify API key is stored exclusively in `apps/api/.env` (`GEOAPIFY_API_KEY`), which is ignored by Git.
- `apps/api/.env.example` documents the `GEOAPIFY_API_KEY=` and `WIKIMEDIA_CONTACT=` placeholders without real values.
- `WIKIMEDIA_CONTACT` identifies the application when communicating with Wikimedia services. It is contact information, not an API key or password.
- Each developer may configure an authorized Geoapify API key and an appropriate contact address in their own local environment.
- The Flutter mobile application calls the internal NestJS API and never embeds or transmits the Geoapify API key directly.
- Existing Mapbox backend and mobile configuration remains unchanged.
- Shared credentials must be managed through the team's approved secret store, as described in `docs/engineering/secrets-management.md`.
- The places feature uses the existing MySQL database to persist its daily Geoapify request budget.
- The internal safety limit is 2,500 requests per UTC day and is not a guarantee of the provider's remaining credit balance.
- Requests are blocked when the budget is exhausted or the budget database is unavailable.

## Dependencies and integration contract

1. **Dev1 (recommendation panel):** Consumes normalized place recommendations and displays available names, categories, addresses, descriptions, photographs, and attribution.
2. **Dev2 (`map`):** Uses place identifiers and geographical coordinates to display recommended place markers.
3. **Dev3 (`routes`):** Provides route geometry through `RouteResult.geometryPoints` and calculates additional driving distance and duration when a recommended place is selected as a waypoint.
4. **Dev4 (`places`):** Implements provider integration, dynamic route-based place discovery, category filtering, duplicate removal, media enrichment, normalized models, and feature tests.
5. **Dev5 (application integration):** Coordinates shared configuration, backend module registration, and application-level integration.

The implementation follows the existing project structure:

- Backend: `apps/api/src/places/`
- Mobile: `apps/mobile/lib/features/places/`

GeoJSON coordinates use `[longitude, latitude]`. Application models expose explicit `latitude` and `longitude` fields to prevent coordinate-order errors.

The normalized place model includes `id`, `name`, `latitude`, `longitude`, `category`, `categories`, `address`, `description`, `photoUrl`, `distanceFromRouteMeters`, `distanceFromStartMeters`, and source and licensing metadata.

Missing optional information must not invalidate an otherwise valid place recommendation.

Straight-line distance from a place to the route is used for filtering and recommendation ordering. Additional driving distance and duration remain the responsibility of Dev3's waypoint routing implementation.

Geoapify and OpenStreetMap attribution must be preserved. Wikipedia descriptions and Wikimedia photographs must comply with their applicable licensing requirements.

The implemented API contract and configuration instructions are documented in [Places Integration](places-integration.md).

## Decision

| Item | Value |
| --- | --- |
| Selected service | Geoapify Places API |
| Description provider | Wikipedia |
| Structured reference provider | Wikidata |
| Photo provider | Wikimedia Commons |
| Map and routing provider | Mapbox — unchanged |
| Geoapify Place Details API | Evaluated during research; not a required runtime dependency |
| Runtime Overpass dependency | No |
| Runtime OpenTripMap dependency | No |
| Runtime Google Places dependency | No |
| Research result | Selected architecture validated through live API requests |
| Research status | Completed |
| Approval status | Pending Product Owner confirmation |
| Approved by | |
| Approval date | |

## Decision update

Following the research completed on 2026-12-05, the recommended architecture was implemented locally through SCRUM-50, SCRUM-51, and SCRUM-52.

- **SCRUM-50:** Geoapify provider integration, environment configuration, HTTP request handling, timeout management, throttling, and provider error handling.
- **SCRUM-51:** Dynamic route sampling, geographical corridor filtering, 25 selected provider categories, category filtering, pagination, duplicate removal, distance-based sorting, and caching.
- **SCRUM-52:** Normalized backend and Flutter models, JSON processing, Wikipedia/Wikidata/Wikimedia media enrichment, source attribution, licensing metadata, and feature tests.

### Implementation validation

| Validation | Result |
| --- | --- |
| Backend build | Successful |
| Backend automated tests | 208 passed, 0 failed |
| Persistent MySQL request budget | Verified |
| Concurrent budget consumption | Verified |
| Antimeridian regression tests | 5 passed, 0 failed |
| Flutter automated tests | 76 passed, 0 failed |
| Android debug APK build | Successful |
| Android standalone places preview | Successful |
| Photo and description retrieval | Verified |
| Media attribution and missing-photo fallback | Verified |
| Observed duplicate museum recommendation | Corrected and verified |

Three real Mapbox route geometries were used to validate the implemented place discovery feature.

| Route | Recommendations returned |
| --- | ---: |
| Antalya – Ankara | 149 |
| Ankara – Eskişehir | 113 |
| Ankara – Kırıkkale | 67 |

These counts were observed before the final duplicate-detection refinement and may vary with provider data, route geometry, search radius, and filtering rules. They do not establish exhaustive coverage of all attractions along each route.

The Android validation was performed using a standalone preview of the Dev4 feature, not the fully integrated shared application.

A local Node.js connectivity issue was observed when requesting Mapbox Directions through Dev3's routing endpoint. The places feature was independently validated using actual Mapbox route geometries obtained outside that endpoint. Dev3's routing implementation was preserved.

A local Mapbox rendering issue was also observed in an isolated Android map test that did not use the places feature. Its root cause has not been confirmed.

### Remaining integration requirements

- Live integration with Dev3's routing endpoint.
- Final recommendation panel integration with Dev1.
- Recommended place marker integration with Dev2.
- Application-wide integration coordinated by Dev5.
- Clean repository setup and GitHub Actions verification.
- Product Owner approval.

Media availability depends on external data coverage. Complete photograph and description coverage is not guaranteed.

SCRUM-49 research is complete and ready for team review. Formal approval and the completion of the shared SCRUM-97 feature remain pending.

See [Places Integration](places-integration.md) for further implementation details.

## References

- [Geoapify Places API](https://apidocs.geoapify.com/docs/places/)
- [Geoapify Place Details API](https://apidocs.geoapify.com/docs/places/place-details/)
- [Geoapify Routing API](https://apidocs.geoapify.com/docs/routing/)
- [Geoapify pricing](https://www.geoapify.com/pricing/)
- [Geoapify pricing details](https://www.geoapify.com/pricing-details/)
- [Google Places API usage and billing](https://developers.google.com/maps/documentation/places/web-service/usage-and-billing)
- [Google Places API policies](https://developers.google.com/maps/documentation/places/web-service/policies)
- [OpenTripMap API](https://dev.opentripmap.org/product)
- [OpenTripMap pricing](https://dev.opentripmap.org/price)
- [Overpass API documentation](https://wiki.openstreetmap.org/wiki/Overpass_API)
- [Overpass API usage guidelines](https://dev.overpass-api.de/overpass-doc/en/preface/commons.html)
- [OpenStreetMap copyright and license](https://www.openstreetmap.org/copyright)
- [MediaWiki PageImages API](https://www.mediawiki.org/wiki/API:Pageimages)
- [MediaWiki TextExtracts API](https://www.mediawiki.org/wiki/Extension:TextExtracts)
- [MediaWiki Imageinfo API](https://www.mediawiki.org/wiki/API:Imageinfo)
- [Wikidata data access](https://www.wikidata.org/wiki/Wikidata:Data_access)
- [Wikimedia Commons content reuse](https://commons.wikimedia.org/wiki/Commons:Reusing_content_outside_Wikimedia)
- [Ankara Castle image source](https://commons.wikimedia.org/wiki/File:Ankara_Castle.jpg)
- [Project Structure and Naming](project-structure.md)
- [Map Service Selection](map-service-selection.md)
- [Routing Service Selection](routing-service-selection.md)
- [Secrets Management](../engineering/secrets-management.md)
- [Places Integration](places-integration.md)
