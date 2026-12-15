# Places Recommendation Optimization and Detour Integration

- **Jira:** SCRUM-54, SCRUM-55, SCRUM-56, SCRUM-57
- **Parent Story:** SCRUM-98
- **Owner:** Dev4
- **Date:** 2026-12-15
- **Status:** Implemented and locally tested; pending pull request and team review

## 1. Overview

This implementation extends the existing historic and tourist places discovery system with improved category classification, optimized recommendation candidate selection, integration with the routing service, additional driving duration calculations, recommendation ranking, and error handling.

The implementation preserves the existing Geoapify integration, media enrichment mechanisms, normalized place model, and shared application architecture.

## 2. Implementation Summary

| Jira | Responsibility | Implementation Status |
| --- | --- | --- |
| SCRUM-54 | Place filtering and classification improvements | Implemented and tested |
| SCRUM-55 | Recommendation candidate selection and API optimization | Implemented and tested |
| SCRUM-56 | Detour calculation integration and recommendation ranking | Implemented and tested |
| SCRUM-57 | Error handling and automated testing | Implemented and tested |

## 3. Recommendation Architecture

The recommendation workflow consists of the following stages:

1. Dev3 calculates the original driving route using Mapbox Directions API.
2. Dev4 receives the calculated route geometry.
3. Geoapify provides nearby historic and tourist places.
4. Invalid, irrelevant, and duplicate recommendations are filtered.
5. Recommendation candidates are selected according to their geographical distance from the route.
6. Dev3 calculates additional driving duration and distance for the selected candidates.
7. Recommendations are ranked according to additional driving duration.
8. Dev1 displays the calculated information in recommendation cards.
9. Dev2 displays the route and place markers on the map.
10. The shared application controller coordinates the recommendation and waypoint workflows.

Existing routing and map service implementations are preserved.

## 4. Place Classification and Filtering

Historic classification has been improved to support places whose explicit historic metadata is unavailable.

The following provider categories can identify historic recommendations:

- Archaeological sites
- Castles
- Forts
- Ruins
- Battlefields
- Historic city gates
- Tombs
- Necropolises
- Tumuli

Explicit non-historic classification remains respected.

Ordinary museums, viewpoints, and other tourist attractions are not automatically classified as historic.

The existing filtering mechanisms continue to provide:

- Category-based filtering.
- Coordinate validation.
- Geographical corridor filtering.
- Duplicate identification.
- Irrelevant place filtering.
- Partial search coverage reporting.

## 5. Recommendation Candidate Selection

The implementation introduces a configurable candidate selection algorithm.

| Configuration | Value |
| --- | --- |
| Default candidate limit | 10 |
| Primary selection criterion | Distance from the original route |
| Secondary selection criterion | Distance from the route start |
| Final tie-breaking criterion | Place identifier |
| Duplicate candidate identifiers | Excluded |
| Original recommendation list | Preserved |

All discovered recommendations remain available to the application. Only the selected candidates are automatically submitted for detour calculation.

Geographical distance is used exclusively as a preliminary candidate selection criterion. It is not presented as additional driving distance or additional driving duration.

The selected candidates are subsequently evaluated using actual routing results.

### API Request Optimization

For a search returning 79 recommendations:

| Metric | Value |
| --- | ---: |
| Discovered recommendations | 79 |
| Default detour candidates | 10 |
| Potential unnecessary calculations avoided | 69 |
| Reduction in candidate calculation calls | 87.34% |

The request reduction is verified using controlled automated tests. Live provider request counts may depend on additional user interactions and routing operations.

The existing Geoapify caching, request throttling, pagination, and persistent daily request-budget mechanisms remain unchanged.

## 6. Detour Calculation Integration

The recommendation system uses Dev3's existing `DetourCalculator` and `RouteService` implementations.

For each selected candidate, the original route is compared with a route containing the candidate as an intermediate waypoint.

Additional driving duration:

    extraDurationSeconds =
        detourRoute.durationSeconds - baselineRoute.durationSeconds

Additional driving distance:

    extraDistanceMeters =
        detourRoute.distanceMeters - baselineRoute.distanceMeters

Both calculations use the original direct route as their reference.

Sightseeing duration remains separate from driving duration.

Signed differences are preserved because the routing provider may return a slightly shorter or faster alternative route.

No estimated or fabricated detour values are assigned to recommendations that have not been calculated.

## 7. Recommendation Ranking

Recommendations with successful detour calculations are ranked in ascending order of additional driving duration.

The ranking mechanism provides the following behavior:

- Recommendations requiring less additional driving time appear first.
- Equal duration values preserve their original ordering.
- Pending and failed calculations appear after successfully calculated recommendations.
- All discovered recommendations remain available.
- Selecting a map marker preserves the existing selected-card priority behavior.

The implementation reuses the existing recommendation ranking function instead of introducing a duplicate sorting mechanism.

## 8. Application Integration

The recommendation calculation service is connected to the shared `RoutePlannerController`.

The controller manages recommendation calculation states and exposes the results to the recommendation screen.

Supported calculation states:

| State | Description |
| --- | --- |
| Pending | Calculation has not been performed |
| Loading | Calculation is in progress |
| Ready | Valid calculation results are available |
| Error | Calculation could not be completed |

Recommendation cards display the available total driving duration, additional driving duration, additional driving distance, and optional sightseeing duration.

Existing map markers, media loading, recommendation selection, and waypoint insertion behavior remain available.

## 9. Error Handling and Cancellation

The implementation protects the recommendation workflow against the following scenarios:

- Empty recommendation lists.
- Duplicate candidate identifiers.
- Invalid candidate limits.
- Individual routing calculation failures.
- Missing calculation results.
- Complete detour service failures.
- Outdated results from previous routes.
- Outdated results following a retry.
- Incorrect baseline selection after waypoint insertion.

A failed detour calculation does not remove the corresponding recommendation or invalidate the original route.

When a new route is requested, recommendation discovery is retried, or the controller is disposed, pending candidate processing is cancelled.

Cancellation prevents remaining candidates from generating unnecessary routing requests. An HTTP request that has already started may complete.

Outdated results are prevented from overwriting the current recommendation state.

## 10. Modified and Added Files

### Backend

- `apps/api/src/places/places.mapper.ts`
- `apps/api/src/places/places.mapper.spec.ts`

### Mobile Application

- `apps/mobile/lib/features/places/place_candidates.dart`
- `apps/mobile/lib/features/places/place_detour_service.dart`
- `apps/mobile/lib/app/create_route_app.dart`
- `apps/mobile/lib/app/route_planner_page.dart`
- `apps/mobile/lib/app/state/route_planner_controller.dart`

### Mobile Tests

- `apps/mobile/test/features/places/place_candidates_test.dart`
- `apps/mobile/test/features/places/place_detour_service_test.dart`
- `apps/mobile/test/app/state/route_planner_detour_test.dart`
- `apps/mobile/test/app/route_planner_detour_page_test.dart`

No new external dependencies or database schema changes were introduced for this implementation.

## 11. Automated Testing

| Test Group | Baseline | Final | Added |
| --- | ---: | ---: | ---: |
| Backend | 250 | 254 | 4 |
| Flutter | 212 | 245 | 33 |
| Total | 462 | 499 | 37 |

Final results:

- Backend: 254 successful tests.
- Flutter: 245 successful tests.
- Failed tests: 0.
- Flutter static analysis: No issues found.

The newly introduced tests cover category classification, candidate selection, request limits, routing integration, duration ranking, cancellation, error recovery, baseline preservation, and recommendation card integration.

### Test Commands

Backend:

    cd apps/api
    npm.cmd run build
    npm.cmd test

Mobile:

    cd apps/mobile
    flutter analyze --no-fatal-infos
    flutter test

## 12. Live Validation

### Ankara to Kırıkkale

The recommendation endpoint was tested using actual Mapbox route geometry and a 5,000-meter search corridor.

| Validation | Result |
| --- | ---: |
| Total recommendations | 79 |
| Historic recommendations | 40 |
| Tourist recommendations | 39 |
| Duplicate identifiers | 0 |
| Recommendations outside the corridor | 0 |
| Planned search coverage complete | True |

Historical and touristic category filters returned the corresponding recommendation groups correctly.

The backend routing endpoint subsequently returned:

- Distance: 72,180 meters.
- Duration: 6,163 seconds.

### Amasya to Afyonkarahisar

The integrated mobile application was tested using the Android emulator and live provider responses.

| Validation | Result |
| --- | --- |
| Original route distance | 597.7 km |
| Original driving duration | 7 hours 33 minutes |
| Recommendation discovery | Successful |
| Map marker display | Successful |
| Detour metric display | Successful |
| Available photo and description display | Successful |
| Waypoint selection | Torumtay Türbesi |
| Updated route distance | 597.6 km |
| Updated driving duration | 7 hours 32 minutes |
| Waypoint confirmation badge | Displayed |

The live test demonstrated that route discovery, recommendation display, detour calculations, and waypoint insertion operate together in the shared application.

## 13. Known Limitations

- External place providers may not provide photographs or descriptions for every recommendation.
- Only the selected candidates receive automatic detour calculations.
- Geographical proximity does not guarantee the lowest additional driving duration across all discovered recommendations.
- Mapbox connection timeouts were observed in the local Node.js fetch environment. Subsequent backend and Android emulator tests succeeded, but permanent resolution of the intermittent connection issue has not been established.
- The live provider request count was not independently instrumented. Candidate request limits were verified through automated tests.
- Cancellation prevents subsequent candidate requests but does not forcibly terminate an already running HTTP request.

## 14. Security and Configuration

Existing environment configuration and secret-management procedures remain unchanged.

Geoapify and server-side routing credentials must remain in the backend environment configuration.

Real API keys, database passwords, environment files, and personal credentials must not be committed to the repository.

Existing media attribution and licensing controls remain preserved.

## 15. Conclusion

The recommendation filtering, candidate optimization, routing integration, ranking, cancellation, and error-handling mechanisms have been implemented and locally validated.

A total of 499 automated tests passed, and the integrated application successfully demonstrated live recommendation discovery, detour metric display, and waypoint insertion.

The implementation is ready for pull request submission and team review, subject to the documented limitations.