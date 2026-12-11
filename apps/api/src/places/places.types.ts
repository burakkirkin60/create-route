
export interface PlacesSearchRequest {
  latitude: number;
  longitude: number;
  radiusMeters: number;
}

export interface GeoapifyPlacesResponse {
  type: 'FeatureCollection';
  features: unknown[];
  [key: string]: unknown;
}

export interface PlaceRecommendation {
  id: string;
  name: string;

  latitude: number;
  longitude: number;

  category: 'historical' | 'touristic';
  categories: string[];

  address: string | null;
  description: string | null;
  photoUrl: string | null;

  descriptionSourceUrl?: string | null;
  descriptionLicense?: string | null;
  descriptionLicenseUrl?: string | null;
  descriptionLanguage?: string | null;

  photoAuthor?: string | null;
  photoLicense?: string | null;
  photoLicenseUrl?: string | null;
  photoSourceUrl?: string | null;
  wikipedia: string | null;
  wikidata: string | null;
  wikimediaCommons: string | null;

  attribution: string | null;
  sourceLicense: string | null;
  sourceUrl: string | null;
}


export type RouteCoordinate = [
  longitude: number,
  latitude: number,
];

export interface RoutePlacesSearchRequest {
  geometry: {
    type: 'LineString';
    coordinates: RouteCoordinate[];
  };

  radiusMeters?: number;
}

export interface RouteSearchPoint {
  latitude: number;
  longitude: number;
  distanceFromStartMeters: number;
}

export interface RoutePlaceRecommendation
  extends PlaceRecommendation {
  distanceFromRouteMeters: number;
  distanceFromStartMeters: number;
}

export interface RoutePlacesSearchResponse {
  places: RoutePlaceRecommendation[];
  routeLengthMeters: number;
  searchedPointCount: number;
  successfulSearchCount: number;
  failedSearchCount: number;
  radiusMeters: number;
  coverageComplete: boolean;

  plannedSearchPointCount: number;
  pageRequestCount: number;
  failedPageCount: number;
  pageLimitReachedCount: number;
  searchRadiusMeters: number;
  radiusLimited: boolean;
  stoppedEarly: boolean;
}

export type PlaceMediaInput = Pick<
  PlaceRecommendation,
  | 'wikipedia'
  | 'wikidata'
  | 'wikimediaCommons'
  | 'description'
  | 'descriptionSourceUrl'
  | 'descriptionLicense'
  | 'descriptionLicenseUrl'
  | 'descriptionLanguage'
  | 'photoUrl'
  | 'photoAuthor'
  | 'photoLicense'
  | 'photoLicenseUrl'
  | 'photoSourceUrl'
> & {
  id?: string;
  name?: string;
  latitude?: number;
  longitude?: number;
};
