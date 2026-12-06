# Places Discovery and Media Integration

## Tasks

- SCRUM-49: Places API research
- SCRUM-50: Geoapify API integration
- SCRUM-51: Route-based places discovery
- SCRUM-52: Place normalization and media enrichment
- Parent task: SCRUM-97

## Architecture

Flutter -> NestJS -> Geoapify Places API

Media enrichment:

Flutter -> NestJS -> Wikipedia / Wikidata / Wikimedia Commons

API credentials are stored on the backend.
No Geoapify API key is required in the mobile application.

## Environment Variables

- GEOAPIFY_API_KEY
- WIKIMEDIA_CONTACT

Configure these variables in apps/api/.env.
Do not commit real credentials.

## Route-Based Places Endpoint

POST /places/along-route

Example request:

```json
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
```

Coordinates use longitude, latitude order.
Production requests must include the complete calculated
route geometry.

Supported categories:

- all
- historical
- touristic

Supported search radius: 1000–20000 meters.

## Response Fields

- places
- routeLengthMeters
- searchedPointCount
- successfulSearchCount
- failedSearchCount
- coverageComplete
- Pagination and coverage diagnostics

Each recommendation contains:

- ID and name
- Latitude and longitude
- Category and provider categories
- Address
- Wikipedia, Wikidata and Wikimedia references
- Distance from route
- Distance from route start
- Source and attribution information

## Route Search Features

- Route geometry validation
- Route sampling
- 25 supported provider categories
- Pagination
- Geographic corridor filtering
- Duplicate detection
- Distance-based sorting
- Category filtering
- Five-minute in-memory route cache
- Request throttling
- Timeout and provider error handling
- Partial result reporting

## Media Endpoint

POST /places/media

Example request:

```json
{
  "name": "Ankara Kalesi",
  "latitude": 39.9414931,
  "longitude": 32.865427,
  "wikipedia": "tr:Ankara Kalesi",
  "wikidata": "Q206225",
  "wikimediaCommons": null
}
```

The endpoint returns available descriptions, photos,
source URLs, author names and license information.

Missing media fields are nullable.
Photos and descriptions are not guaranteed for every place.

Media is loaded on demand instead of requesting
all place details simultaneously.

## Mobile Integration

Files:

- lib/features/places/place_models.dart
- lib/features/places/places_service.dart
- lib/features/places/places_panel.dart

PlacesService.fetchForRoute(RouteResult route)
converts Dev3 route coordinates to GeoJSON format.

PlacesPanel receives a RouteResult and PlacesService.

Example:

```dart
PlacesPanel(
  route: routeResult,
  service: placesService,
)
```

The parent widget must provide bounded layout constraints
and manage the service lifecycle.

Android emulator backend address:

http://10.0.2.2:3000

## Responsibilities

Dev3:
Provide calculated driving route geometry and detour times.

Dev4:
Discover, normalize, filter and enrich nearby places.

Dev1:
Integrate recommendations into the final bottom panel.

Dev2:
Integrate recommended place markers into the map.

Dev5:
Coordinate application-wide integration.

## Test Results

- Backend automated tests: 196 passed
- Mobile automated tests: 3 passed
- Android APK build: successful
- Android emulator backend connection: successful

Real route tests performed:

- Antalya - Ankara
- Ankara - Eskisehir
- Ankara - Kirikkale

Android media verification:

- Ankara Castle: photo and description
- Ankara Painting and Sculpture Museum:
  photo and description
- Aziz Klemens Church:
  description and fallback image placeholder

## Known Limitations

- External provider coverage is not exhaustive.
- Missing media is displayed using fallback content.
- Duplicate detection is heuristic.
- Route proximity is not additional driving time.
- Cache and request budgets are stored in memory.
- Dev3 Mapbox connectivity requires resolution.
- Main application navigation and final map/panel
  integration require coordination with Dev1, Dev2,
  Dev3 and Dev5.
- The standalone Android preview was used for testing;
  full application integration is not yet verified.
- Mapbox currently emits a Kotlin Gradle Plugin
  compatibility warning. Android build is successful.