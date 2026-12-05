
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

  wikipedia: string | null;
  wikidata: string | null;
  wikimediaCommons: string | null;

  attribution: string | null;
  sourceLicense: string | null;
  sourceUrl: string | null;
}


