export const RECOMMENDED_PLACE_CATEGORIES = [
  'tourism.sights.archaeological_site',
  'tourism.sights.castle',
  'tourism.sights.fort',
  'tourism.sights.ruines',
  'tourism.sights.battlefield',
  'tourism.sights.building',
  'tourism.sights.bridge',
  'tourism.sights.city_gate',
  'tourism.sights.manor',
  'tourism.sights.tower',
  'tourism.sights.lighthouse',
  'tourism.sights.monastery',
  'tourism.sights.place_of_worship',
  'tourism.sights.memorial.monument',
  'tourism.sights.memorial.tomb',
  'tourism.sights.memorial.necropolis',
  'tourism.sights.memorial.tumulus',
  'tourism.attraction.viewpoint',
  'entertainment.museum',
'beach',
'national_park',
'natural.mountain.cave_entrance',
'natural.water.bay',
'natural.water.hot_spring',
'leisure.park.nature_reserve',
] as const;

export function isRecommendedPlace(
  categories: readonly string[],
): boolean {
  return categories.some(category =>
    RECOMMENDED_PLACE_CATEGORIES.some(
      allowed =>
        category === allowed ||
        category.startsWith(`${allowed}.`),
    ),
  );
}
