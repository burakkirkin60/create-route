# Places Service Selection

- **Jira:** SCRUM-49 (parent story SCRUM-97)
- **Owner:** Dev4
- **Status:** Proposed (Pending Product Owner Approval)
- **Date:** 2026-12-05

## Context

Create Route needs a places service that discovers historic and tourist attractions along a road trip between two cities in Türkiye. Discovered places will be displayed in the recommendation panel and marked on the map.

This document compares candidate places APIs and proposes a solution compatible with the existing Flutter mobile client (`apps/mobile`), NestJS backend (`apps/api`), and Mapbox infrastructure.

## Requirements

1. Support historic and tourist place searches throughout Türkiye.
2. Support coordinate-based searches with a configurable radius and category filters.
3. Return unique place identifiers, names, coordinates, categories, and addresses when available.
4. Provide descriptions and photographs when available.
5. Accept route geometry returned by Dev3's routing service.
6. Be compatible with Dev2's Mapbox map implementation.
7. Provide normalized place data for the recommendation panel and waypoint routing.
8. Provide predictable free-tier limits at student-project scale.
9. Keep API credentials outside the GitHub repository and mobile client.
10. Handle duplicate places, missing data, network failures, and empty results.

## Options compared

| Criteria | Google Places | Geoapify Places | OpenTripMap | OpenStreetMap / Overpass |
| --- | --- | --- | --- | --- |
| Türkiye coverage | Broad commercial dataset | OpenStreetMap-based coverage | Tourism-oriented open data | Community-maintained data |
| Coordinate and radius search | Yes | Yes | Yes | Yes |
| Category filtering | Place types | Hierarchical categories | Attraction kinds | OSM tags |
| Place identifier | Place ID | Place ID | XID | Element type and ID |
| Address | Available | Available | Data-dependent | Data-dependent |
| Description and photos | Available for eligible places | Additional enrichment required | Data-dependent | Data-dependent |
| Response format | JSON | GeoJSON | JSON / GeoJSON | JSON / XML |
| Free tier | Monthly SKU-specific caps | 3,000 credits/day | 5,000 requests/day for non-commercial use | Public instance usage policies apply |
| Account / key | Billing account and API key | Free account and API key | Account and API key | No key required for public instances |
| Mapbox compatibility | Map display restrictions | Compatible with required attribution | Subject to licensing conditions | Compatible with ODbL obligations |
| Live testing | Not performed | Successful | Registration blocked by CAPTCHA | Partially successful |
| Main risk | Billing and usage restrictions | Missing media information | Variable coverage and account access | Public server availability |

### Notes

- **Google Places:** Provides extensive place data, descriptions, and photographs. However, billing requirements and restrictions on displaying Places API content on non-Google maps make it unsuitable for the existing Mapbox-based implementation.
- **Geoapify:** Provides coordinate-based searches, hierarchical categories, GeoJSON responses, and a free plan with 3,000 credits/day. Live requests returned historic and tourist places in multiple Turkish cities.
- **OpenTripMap:** Focuses on tourist attractions and combines open data sources. Live testing could not be performed because account registration was blocked by a CAPTCHA issue.
- **OpenStreetMap / Overpass:** Provides flexible geographical queries without requiring an API key on public instances. Initial testing returned valid place records, but subsequent requests encountered server errors and timeouts.

## Recommendation

**Geoapify Places API with Wikipedia and Wikimedia Commons enrichment.**

Geoapify provides the geographical search capabilities, category filters, and structured responses required by Create Route. Wikipedia and Wikimedia Commons will supplement available place information with descriptions and licensed photographs.

The existing Mapbox Maps and Directions implementations will remain unchanged.

Overpass may be reconsidered as a future alternative but will not be a runtime dependency of the initial implementation.

## Live API tests

Live research tests were performed using PowerShell and curl on 2026-12-05. These tests evaluate external API capabilities, not the completed application.

### Test 1 — Coordinate-based search

Request:

`GET https://api.geoapify.com/v2/places?categories=tourism.sights,tourism.attraction&filter=circle:32.8597,39.9334,10000&limit=20&lang=tr&apiKey=YOUR_API_KEY`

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

### Test 3 — Antalya–Ankara route search

A sample driving route was obtained using Geoapify Routing API for research purposes only.

`GET https://api.geoapify.com/v1/routing?waypoints=36.8969,30.7133%7C39.9334,32.8597&mode=drive&format=geojson&apiKey=YOUR_API_KEY`

The inspected geometry segment contained 4,955 coordinates. Five sample points were selected and queried using a 10 km radius and a limit of 20 results.

| Longitude | Latitude | Named records |
| --- | --- | ---: |
| 30.713273 | 36.896879 | 10 |
| 31.475568 | 37.201322 | 0 |
| 32.256970 | 37.885145 | 2 |
| 33.063632 | 39.077204 | 4 |
| 32.859693 | 39.933399 | 14 |
| Total | | 30 |

Returned places included Kızıkören Han, Altınapa Han, Bahadırlı Höyüğü, Çöpler Höyüğü, Bahçehisar Höyüğü, and Gökmere Höyüğü.

The total represents named records before duplicate removal. The second sample contained no named records.

**Result:** Passed for sampled searches. Continuous route coverage and corridor filtering remain implementation tasks under SCRUM-51.

The final application will use Dev3's Mapbox route geometry instead of Geoapify Routing API.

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

The response also contained a provider-specific place identifier and address information. Wikipedia references were available, but no direct description or photo URL was returned.

**Result:** Passed.

### Test 5 — Description and photo retrieval

Request:

`GET https://tr.wikipedia.org/w/api.php?action=query&prop=extracts%7Cpageimages&exintro=1&explaintext=1&exsentences=2&piprop=thumbnail%7Cname&pithumbsize=500&titles=Ankara%20Kalesi&redirects=1&format=json&formatversion=2`

The response contained an introductory description, a thumbnail URL, and the image filename `Ankara_Castle.jpg`. The returned description was partially truncated and requires formatting during implementation.

The image license was separately verified against the Wikimedia Commons source page.

| Field | Value |
| --- | --- |
| Image | Ankara_Castle.jpg |
| Author | Bernard Gagnon |
| Selected license | CC BY-SA 3.0 |
| License URL | https://creativecommons.org/licenses/by-sa/3.0/ |
| Source | https://commons.wikimedia.org/wiki/File:Ankara_Castle.jpg |

**Result:** Description and photo metadata retrieval passed. The example image license was verified through the source page. Automated license retrieval and attribution display remain implementation tasks.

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

Different category filters and result selection methods prevent a direct coverage comparison.

**Result:** Partial success. Geoapify demonstrated more consistent availability during the evaluated requests.

## Cost and usage controls

- Geoapify Free: 3,000 credits/day, up to 5 requests/second, no payment card required.
- Places API: 1 credit per 20 returned places, subject to minimum request charges.
- Basic Place Details requests require 1 credit; additional features may consume more credits.
- Geoapify API 10: 10,000 credits/day, $59/month when billed monthly.
- OpenTripMap Free: 5,000 requests/day for non-commercial use.
- Google Places: SKU-based billing with applicable monthly free usage caps.
- Public Overpass endpoints: no subscription required, but shared infrastructure restrictions apply.
- Limit route sampling requests, remove duplicates before enrichment, and enforce bounded concurrency and timeouts.
- Handle rate limits without repeated uncontrolled requests.

The project will use the free plan. No paid subscription will be activated without team approval. Pricing and limits may change.

## API key management

- Store `GEOAPIFY_API_KEY` in the ignored `apps/api/.env` file.
- Add only an empty placeholder to `apps/api/.env.example`, in coordination with Dev5.
- Perform provider requests through the NestJS backend.
- Never expose real credentials in Flutter, GitHub commits, Jira comments, or application logs.
- Preserve existing Mapbox configuration.
- Follow `docs/engineering/secrets-management.md`.

## Dependencies and integration contract

- **Dev1:** Consume normalized recommendations and display available descriptions, photographs, and attribution.
- **Dev2:** Use place identifiers and coordinates to display map markers.
- **Dev3:** Provide route geometry through `RouteResult.geometryPoints` and calculate additional waypoint driving time.
- **Dev4:** Implement API integration, route sampling, place discovery, category filtering, duplicate removal, media enrichment, data normalization, and feature tests.
- **Dev5:** Coordinate application-level integration, backend module registration, and shared configuration.

The implementation will use `apps/api/src/places/` and `apps/mobile/lib/features/places/`, following the existing project structure and naming conventions.

GeoJSON coordinates use `[longitude, latitude]`. Application models will expose explicit `latitude` and `longitude` fields to prevent coordinate-order errors.

The proposed normalized response will include `id`, `name`, `latitude`, `longitude`, `category`, `categories`, `address`, `description`, `photoUrl`, `distanceFromRouteMeters`, and source and attribution metadata. Optional information must not invalidate an otherwise valid place.

Provider failures, invalid JSON, missing data, duplicate records, and empty responses will be handled explicitly. A failed request must be distinguishable from a successful search with no results.

Geoapify and OpenStreetMap attribution must be preserved. Wikipedia descriptions and Wikimedia photographs must comply with their applicable licenses.

## Development and validation

| Jira | Responsibility |
| --- | --- |
| SCRUM-50 | Implement provider integration and HTTP error handling |
| SCRUM-51 | Implement dynamic route sampling, category filtering, and duplicate removal |
| SCRUM-52 | Implement normalized models, JSON processing, and unit tests |
| SCRUM-97 | Deliver the working historic and tourist places feature |

Before completing SCRUM-97, verify backend builds and tests, Flutter analysis and tests, live route searches, Android emulator integration, GitHub Actions, and clean repository setup.

The completed feature must display recommendations and corresponding map markers for dynamically generated routes without requiring hard-coded city pairs.

Developers must be able to clone the repository and run the application after completing the documented local configuration and supplying authorized API credentials.

## Decision

| Item | Value |
| --- | --- |
| Recommended provider | Geoapify Places API |
| Additional details | Geoapify Place Details API |
| Description provider | Wikipedia |
| Photo provider | Wikimedia Commons |
| Map and routing provider | Mapbox — unchanged |
| Runtime Overpass dependency | No |
| Research tests | Geoapify and Wikipedia retrieval successful; Overpass partially successful |
| Example image license | Verified through Wikimedia Commons source page |
| Application implementation | Pending |
| Approval status | Pending |
| Approved by | |
| Approval date | |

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
- [Wikimedia Commons content reuse](https://commons.wikimedia.org/wiki/Commons:Reusing_content_outside_Wikimedia)
- [Ankara Castle image source](https://commons.wikimedia.org/wiki/File:Ankara_Castle.jpg)
- [Project Structure and Naming](project-structure.md)
- [Map Service Selection](map-service-selection.md)
- [Routing Service Selection](routing-service-selection.md)
- [Secrets Management](../engineering/secrets-management.md)