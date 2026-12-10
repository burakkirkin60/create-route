# Places Service Selection

- **Jira:** SCRUM-49 (parent story SCRUM-97)
- **Owner:** Dev4
- **Status:** Proposed (Pending Product Owner Approval)
- **Date:** 2026-12-05
- **Last updated:** 2026-12-07

## Context

Create Route discovers historic and tourist attractions along or near a driving route between two user-selected cities in Türkiye. Discovered places will be displayed in the recommendation panel and marked on the map. Users will be able to select recommended places as intermediate waypoints during their journey.

This document compares candidate places APIs and proposes a solution compatible with the existing NestJS backend (`apps/api`), Flutter mobile client (`apps/mobile`), and Mapbox infrastructure.

The places discovery feature must work dynamically with route coordinates without requiring predefined city pairs or manually maintained attraction lists.

## Requirements

1. Support historic and tourist place searches throughout Türkiye.
2. Support coordinate-based searches with a configurable search radius.
3. Support category-based filtering for historic and tourist attractions.
4. Return unique place identifiers, names, coordinates, categories, and addresses when available.
5. Provide short descriptions and photographs when available.
6. Accept route geometry returned by Dev3's routing service.
7. Be compatible with Dev2's Mapbox map implementation.
8. Provide normalized place data for the recommendation panel and waypoint routing.
9. Provide predictable free-tier limits without upfront payment requirements for a student project.
10. Support server-side execution via NestJS (`apps/api`) so credentials remain isolated from the mobile client per `docs/engineering/secrets-management.md`.
11. Handle duplicate places, missing information, network failures, provider rate limits, and empty results.
12. Preserve source attribution and applicable licensing information.

## Options compared

| Criteria | Google Places API | Geoapify Places API | OpenTripMap API | OpenStreetMap / Overpass API |
| --- | --- | --- | --- | --- |
| Türkiye coverage | Broad commercial place database | OpenStreetMap-based coverage | Tourism-oriented open data | Community-maintained geographical data |
| Coordinate and radius search | Yes | Yes | Yes | Yes |
| Route-based search | Nearby Search and supported route-related search features | Coordinate-based route sampling and geographical filtering | Radius-based queries around route points | Flexible geographical queries around route points |
| Category filtering | Place types | Hierarchical categories | Attraction kinds | OpenStreetMap tags |
| Place identifier | Place ID | Place ID | XID | OSM element type and ID |
| Name and coordinates | Available | Available | Available | Data-dependent |
| Address information | Available | Available | Data-dependent | Data-dependent |
| Description availability | Available for eligible places | Additional enrichment generally required | Data-dependent | Data-dependent |
| Photograph availability | Dedicated Place Photos service | Additional enrichment generally required | Data-dependent | Data-dependent |
| Response format | JSON | GeoJSON | JSON / GeoJSON | JSON / XML |
| Free tier & billing setup | SKU-specific monthly free usage caps; billing account required | 3,000 credits/day; free account and API key | 5,000 requests/day for non-commercial use | No subscription required for public instances; usage restrictions apply |
| Mapbox compatibility | Restrictions on displaying Places API content on non-Google maps | Compatible with required attribution | Subject to applicable licensing conditions | Compatible with ODbL obligations |
| Integration complexity | Moderate | Low to moderate | Moderate | Moderate to high |
| Live testing | Not performed | Successful | Registration blocked by CAPTCHA | Partially successful |
| Main risk | Billing and map display restrictions | Missing descriptions and photographs | Variable coverage and account accessibility | Public server availability and response latency |

Pricing and usage limits reflect the research conducted on 2026-12-05. Provider plans and conditions may change.

### Notes

- **Google Places API:** Provides extensive place data, category filtering, geographical searches, descriptions, and photographs. However, billing requirements and restrictions on displaying Places API content on non-Google maps make it unsuitable for the initial Mapbox-based implementation. Evaluation was based on documentation; live API testing was not performed.

- **Geoapify Places API:** Provides coordinate-based searches, hierarchical categories, structured place identifiers, and GeoJSON responses. Live requests successfully returned historic and tourist attractions in multiple Turkish cities. Descriptions and direct photograph URLs are not consistently available, requiring additional media enrichment.

- **OpenTripMap API:** Focuses on tourist attractions and combines information from multiple open data sources. Documentation and pricing were evaluated, but account registration was blocked by a CAPTCHA issue. An API key could not be obtained, so live API validation was not performed. This limitation does not establish that the API itself is defective.

- **OpenStreetMap / Overpass API:** Provides flexible geographical queries using historic and tourism-related OSM tags. Initial testing returned valid place records, but subsequent requests encountered HTTP errors, server-side database errors, and timeouts. Public infrastructure availability was less consistent than Geoapify during the evaluated requests.

- **Wikipedia / Wikidata / Wikimedia Commons:** Suitable supplementary sources for descriptions, structured place references, photographs, and licensing metadata. Media availability depends on the underlying source coverage.

- **Openverse / Flickr:** Evaluated and implemented locally as an additional photograph fallback. Results require place identity, source, and license validation. The expanded media search improved coverage only slightly and introduced additional latency.

## Recommendation

**Geoapify Places API with Wikipedia, Wikidata, and Wikimedia Commons enrichment, invoked through the NestJS backend (`apps/api`).**

- **Geographical Search:** Supports coordinate and radius-based queries with hierarchical place categories, including historic buildings, monuments, museums, castles, archaeological sites, and tourist attractions.

- **Mapbox Compatibility:** Returns geographical coordinates that can be consumed by Dev2's map implementation, subject to applicable attribution requirements.

- **Route Readiness:** Supports searching around dynamically generated route points without requiring predefined city pairs.

- **Cost:** The free-tier usage limits identified during research are suitable for initial student-project development without activating a paid subscription.

- **Media Enrichment:** Wikipedia provides available descriptions, Wikidata provides structured references and image identifiers, and Wikimedia Commons provides available photographs and licensing metadata.

- **Integration:** GeoJSON responses can be normalized into common backend and Flutter place models.

- **Credential Security:** Provider requests are executed through the backend so the Geoapify API key remains outside the Flutter application.

- **Validation:** Successful live requests demonstrated the required geographical search capabilities in multiple Turkish cities and sampled intercity route locations.

The existing Mapbox Maps and Directions implementations remain unchanged.

**Media fallback:** Openverse / Flickr is available in the expanded media enrichment implementation when the primary photograph sources do not return a suitable result. Its coverage and performance require further optimization.

**Potential future alternative:** OpenStreetMap / Overpass may be reconsidered if the project requires another geographical place provider. It is not an automatic fallback or required runtime dependency of the selected implementation.

## Live API tests

Live research tests were performed using PowerShell and curl on 2026-12-05. These tests evaluate external API capabilities rather than the completed shared application.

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

The request returned 20 records around Ankara, including 14 named places.

Example results included Ankara Kalesi, Atatürk Köşkü, Zafer Kulesi, and Hürriyet Kulesi.

The response confirmed that geographical coordinates, radius-based filters, and tourism categories can be used together.

**Result:** Passed.

### Test 2 — Multiple locations in Türkiye

| City | Example returned places | Result |
| --- | --- | --- |
| Ankara | Ankara Kalesi, Atatürk Köşkü | Passed |
| Antalya | II. Attalos, The Martyrs monument | Passed |
| Konya | Sırçalı Medrese, Gevale Kalesi, Horozlu Han | Passed |
| Nevşehir | Karayazı Tümülüsü, Aşıklı Dağı | Passed |

The results demonstrate geographical search capabilities in different Turkish cities but do not establish complete coverage of all 81 provinces.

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

```json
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
```

The response also contained a provider-specific place identifier and address information.

Wikipedia references were available, but no direct description or photograph URL was returned.

The Place Details API is used conditionally in the current implementation to supplement missing media references. It is not required for every place discovery request.

**Result:** Passed.

### Test 5 — Description and photograph retrieval

Request:

`GET https://tr.wikipedia.org/w/api.php?action=query&prop=extracts%7Cpageimages&exintro=1&explaintext=1&exsentences=2&piprop=thumbnail%7Cname&pithumbsize=500&titles=Ankara%20Kalesi&redirects=1&format=json&formatversion=2`

The response contained an introductory description, a thumbnail URL, and the image filename `Ankara_Castle.jpg`.

The returned description was partially truncated and required appropriate presentation during implementation.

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

```text
[out:json][timeout:25];
(
  nwr["historic"]["name"](around:10000,36.896879,30.713273);
  nwr["tourism"~"museum|attraction"]["name"](around:10000,36.896879,30.713273);
);
out center 20;
```

The successful alternative endpoint response contained 20 named records after UTF-8 decoding and JSON parsing.

Returned places included Antalya Oyuncak Müzesi, İki Kapılı Han, Pazar Hamamı, and Aşağı Düden Şelalesi.

Subsequent requests encountered HTTP 406 errors, a query transmission error, server-side database errors, and a 60-second timeout. One server error was returned as HTML with HTTP 200 status.

| Criterion | Geoapify | Overpass |
| --- | --- | --- |
| Antalya named records | 10 | 20 |
| Five-point route search | Successful | Incomplete |
| Observed availability | Consistent | Intermittent |

Different category filters and result selection methods prevent a direct comparison of overall provider coverage.

**Result:** Partial success. Geoapify demonstrated more consistent availability during the evaluated requests.

### Test 7 — OpenTripMap registration

OpenTripMap documentation and pricing information were evaluated. Account registration was attempted, but the CAPTCHA could not be completed.

An API key was not obtained, so live requests were not performed.

**Result:** Live validation blocked by account registration.

### Research test summary

| Test | Result |
| --- | --- |
| Geoapify coordinate-based search | Passed |
| Geoapify multiple-city search | Passed |
| Geoapify sampled route search | Passed |
| Geoapify place details | Passed |
| Wikipedia description retrieval | Passed |
| Wikimedia example photograph and license verification | Passed |
| Overpass place search | Partial success |
| OpenTripMap registration and live testing | Blocked |
| Google Places live testing | Not performed |

The selected primary providers were validated through successful live requests. The incomplete evaluation of alternative providers does not establish that those providers are unsuitable for every use case.

## Cost and usage controls

The following pricing and usage limits reflect the research conducted on 2026-12-05. Provider plans and conditions may change.

- Geoapify Free: 3,000 credits/day, up to 5 requests/second, no payment card required.
- Geoapify Places API: 1 credit per 20 returned places, subject to minimum request charges.
- Basic Geoapify Place Details requests require 1 credit; additional features may consume more credits.
- Geoapify API 10: 10,000 credits/day, $59/month when billed monthly.
- OpenTripMap Free: 5,000 requests/day for non-commercial use.
- Google Places: SKU-based billing with applicable monthly free usage caps.
- Public Overpass endpoints: no subscription required, but shared infrastructure restrictions apply.
- Wikimedia and Openverse services must be used according to their applicable usage and content-reuse policies.

The project will initially use the free plan. No paid subscription will be activated without team approval.

To reduce unnecessary provider requests:

- Sample route points dynamically using distance-based intervals.
- Limit geographical queries, pagination, and concurrent provider requests.
- Apply provider-supported category filters.
- Remove duplicate places before media enrichment.
- Cache repeated route searches and successful media API responses.
- Retrieve descriptions and photographs on demand rather than requesting media for every recommendation simultaneously.
- Apply request timeouts, bounded retries, and rate-limit handling.
- Record external API failures and media rejection reasons.
- Monitor API usage, especially when multiple developers share the same provider key.

The places feature uses the existing MySQL database to persist its daily Geoapify request budget.

The internal safety limit is 2,500 requests per UTC day. This request limit is separate from the provider's credit-based quota and does not guarantee the remaining provider credit balance.

Requests are blocked when the internal budget is exhausted or the budget database is unavailable.

## API key management

- The Geoapify API key is stored exclusively in `apps/api/.env` (`GEOAPIFY_API_KEY`), which is ignored by Git.
- `apps/api/.env.example` documents the `GEOAPIFY_API_KEY=` and `WIKIMEDIA_CONTACT=` placeholders without real values.
- `WIKIMEDIA_CONTACT` identifies the application when communicating with Wikimedia services. It is contact information, not an API key or password.
- Each developer may configure an authorized Geoapify API key and an appropriate contact address in their own local environment.
- The Flutter mobile application (`apps/mobile`) calls the internal NestJS API and never embeds or transmits the Geoapify API key directly.
- Existing Mapbox backend and mobile configuration remains unchanged.
- Shared credentials must be managed according to `docs/engineering/secrets-management.md`.
- Real API credentials must not be included in GitHub commits, Jira comments, or application logs.

## Media and licensing

- **Place Data:** Geoapify and underlying OpenStreetMap attribution must be preserved according to applicable provider terms and ODbL obligations.

- **Descriptions:** Wikipedia and other verified source descriptions must retain their applicable source, language, and licensing metadata. Shortened descriptions must be presented according to the relevant content-reuse conditions.

- **Photographs:** Wikimedia Commons and Openverse photograph URLs may be displayed when the photograph belongs to the recommended place and its applicable usage conditions are satisfied.

- **Photo Attribution:** The normalized media model preserves the photograph URL, author or required attribution, license, license URL, and original source URL when applicable.

- **License Validation:** Supported licenses include CC BY, CC BY-SA, CC0, and verified public domain information. Explicitly supported additional licenses may also be accepted by the implementation. Missing license URLs may be recovered when the underlying license is clearly identifiable.

- **Unsupported Media:** Photographs with unclear usage rights, unsupported licenses, conflicting metadata, or missing required attribution information are excluded.

- **Missing Media:** A missing photograph or description must not invalidate an otherwise valid place recommendation. The application must provide appropriate fallback content.

Complete photograph and description coverage cannot be guaranteed because availability depends on external data sources, place matching, licensing metadata, and provider accessibility.

## Dependencies and integration contract

1. **Dev1 (`recommendation panel`):** Consumes normalized place recommendations and displays available names, categories, addresses, descriptions, photographs, and attribution.

2. **Dev2 (`map`):** Uses place identifiers and geographical coordinates to display recommended place markers through the existing Mapbox map implementation.

3. **Dev3 (`routes`):** Provides route geometry through `RouteResult.geometryPoints` and calculates additional driving distance and duration when a recommended place is selected as a waypoint.

4. **Dev4 (`places`):** Implements provider integration, dynamic route-based place discovery, category filtering, duplicate removal, distance-based ordering, media enrichment, normalized models, and feature tests.

5. **Dev5 (`application integration`):** Coordinates shared configuration, backend module registration, application-level integration, and data exchange between feature modules.

The implementation follows the existing project structure:

- Backend: `apps/api/src/places/`
- Mobile: `apps/mobile/lib/features/places/`

GeoJSON coordinates use `[longitude, latitude]`. Application models expose explicit `latitude` and `longitude` fields to prevent coordinate-order errors.

The normalized place model includes `id`, `name`, `latitude`, `longitude`, `category`, `categories`, `address`, `description`, `photoUrl`, `distanceFromRouteMeters`, `distanceFromStartMeters`, and source and licensing metadata.

Optional information may be null. Missing optional information must not invalidate an otherwise valid recommendation.

Straight-line distance from a place to the route is used for geographical filtering and recommendation ordering. Additional driving distance and duration remain the responsibility of Dev3's waypoint routing implementation.

The implemented API contract and configuration instructions are documented in [Places Integration](places-integration.md).

## Decision

| Item | Value |
| --- | --- |
| Selected service | Geoapify Places API |
| Additional place details | Geoapify Place Details API — conditional media reference enrichment |
| Description provider | Wikipedia, with verified supplementary descriptions when available |
| Structured reference provider | Wikidata |
| Primary photograph provider | Wikimedia Commons |
| Additional photograph fallback | Openverse / Flickr |
| Map and routing provider | Mapbox — unchanged |
| Runtime Overpass dependency | No |
| Runtime OpenTripMap dependency | No |
| Runtime Google Places dependency | No |
| Research status | Completed |
| Approval status | Pending Product Owner confirmation |
| Approved by | Burak Kirkin (Product Owner) — *Pending confirmation* |
| Approval date | Pending |

## Decision update

Following the research completed on 2026-12-05, the recommended architecture was implemented locally through SCRUM-50, SCRUM-51, and SCRUM-52.

- **SCRUM-50:** Geoapify provider integration, environment configuration, HTTP request handling, response validation, timeout management, request throttling, provider error handling, and persistent request-budget controls.

- **SCRUM-51:** Dynamic route sampling, geographical corridor filtering, 25 selected provider categories, category filtering, bounded pagination, duplicate removal, distance-based sorting, caching, and partial coverage diagnostics.

- **SCRUM-52:** Normalized backend and Flutter models, JSON processing, Wikipedia/Wikidata/Wikimedia media enrichment, supplementary photograph retrieval, source attribution, licensing metadata, missing-media fallback, and feature tests.

### Implementation validation

| Validation | Result |
| --- | --- |
| Backend build | Successful |
| Existing backend automated tests | 244 passed, 0 failed |
| Additional media regression tests | 22 passed, 0 failed |
| Persistent MySQL request budget | Verified |
| Concurrent budget consumption | Verified |
| Antimeridian regression tests | 5 passed, 0 failed |
| Flutter automated tests (2026-12-06) | 76 passed, 0 failed |
| Android debug APK build (2026-12-06) | Successful |
| Android standalone places preview | Successful |
| Category filtering | Implemented and tested |
| Duplicate detection | Implemented and tested |
| Photograph and description retrieval | Verified with partial coverage |
| Media attribution and missing-photo fallback | Verified |
| External media failure diagnostics | Implemented |
| Full shared application integration | Pending |
| Clean repository setup verification | Pending |
| GitHub Actions verification | Pending |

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

### Media validation update — 2026-12-07

Additional media enrichment improvements were implemented and evaluated using the same 20 raw place records from Konya.

The implementation includes:

- Detailed photograph rejection statistics.
- External API error and timeout diagnostics.
- Expanded coordinate-based photograph searches.
- Turkish and English alternative name searches.
- Improved place identity matching.
- Additional license metadata validation.
- Openverse / Flickr photograph fallback.
- Supplementary description retrieval.
- Preservation of existing valid media results.

| Measurement | Baseline | Expanded media search |
| --- | ---: | ---: |
| Tested place records | 20 | 20 |
| Photographs available | 10 | 11 |
| Photographs unavailable | 10 | 9 |
| Descriptions available | 9 | 10 |
| Descriptions unavailable | 11 | 10 |
| Photograph availability | 50% | 55% |
| Description availability | 45% | 50% |
| Backend endpoint request errors | 0 | 0 |
| Existing media results lost | — | 0 |
| Sequential test duration | 137.40 seconds | 384.36 seconds |

The evaluated records included duplicate place entries. The percentages therefore represent record-level availability rather than unique attraction coverage.

The expanded search returned one additional photograph and one additional description without losing existing media results.

However, the additional queries significantly increased the total test duration. The measured duration represents a sequential batch test of 20 records and should not be interpreted as the loading time of a single mobile recommendation.

The absence of backend endpoint errors does not establish that every external Wikimedia or Openverse request was successful. External provider failures are handled independently and recorded through diagnostic information.

The current results demonstrate functional media retrieval but do not establish satisfactory media coverage or performance for production use. Further optimization is required.

There is currently insufficient evidence to attribute the missing media exclusively to free-tier usage restrictions.

### Remaining integration requirements

- Live integration with Dev3's routing endpoint.
- Final recommendation panel integration with Dev1.
- Recommended place marker integration with Dev2.
- Application-wide integration coordinated by Dev5.
- Media retrieval performance optimization.
- Further evaluation of photograph and description availability.
- Clean repository setup and GitHub Actions verification.
- Product Owner approval.

SCRUM-49 research is complete and ready for team review. The selected service satisfies the evaluated geographical search and integration requirements.

Formal Product Owner approval and completion of the shared SCRUM-97 feature remain pending.

See [Places Integration](places-integration.md) for further implementation details.

## References

- [Geoapify Places API Documentation](https://apidocs.geoapify.com/docs/places/)
- [Geoapify Place Details API Documentation](https://apidocs.geoapify.com/docs/places/place-details/)
- [Geoapify Routing API Documentation](https://apidocs.geoapify.com/docs/routing/)
- [Geoapify Pricing & Free Tier Limits](https://www.geoapify.com/pricing/)
- [Geoapify Pricing Details](https://www.geoapify.com/pricing-details/)
- [Google Places API Documentation](https://developers.google.com/maps/documentation/places/web-service)
- [Google Places API Usage and Billing](https://developers.google.com/maps/documentation/places/web-service/usage-and-billing)
- [Google Places API Policies](https://developers.google.com/maps/documentation/places/web-service/policies)
- [OpenTripMap API Documentation](https://dev.opentripmap.org/product)
- [OpenTripMap Pricing](https://dev.opentripmap.org/price)
- [Overpass API Documentation](https://wiki.openstreetmap.org/wiki/Overpass_API)
- [Overpass API Usage Guidelines](https://dev.overpass-api.de/overpass-doc/en/preface/commons.html)
- [OpenStreetMap Copyright and License](https://www.openstreetmap.org/copyright)
- [MediaWiki PageImages API](https://www.mediawiki.org/wiki/API:Pageimages)
- [MediaWiki TextExtracts API](https://www.mediawiki.org/wiki/Extension:TextExtracts)
- [MediaWiki Imageinfo API](https://www.mediawiki.org/wiki/API:Imageinfo)
- [Wikidata Data Access](https://www.wikidata.org/wiki/Wikidata:Data_access)
- [Wikimedia Commons Content Reuse](https://commons.wikimedia.org/wiki/Commons:Reusing_content_outside_Wikimedia)
- [Ankara Castle Image Source](https://commons.wikimedia.org/wiki/File:Ankara_Castle.jpg)
- [Openverse API Documentation](https://api.openverse.org/v1/)
- [Project Structure and Naming](project-structure.md)
- [Map Service Selection](map-service-selection.md)
- [Routing Service Selection](routing-service-selection.md)
- [Secrets Management](../engineering/secrets-management.md)
- [Places Integration](places-integration.md)