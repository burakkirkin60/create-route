import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import {
  completePlaceMedia,
  matchesNearbyPhoto,
} from './places-media-fallback.js';

test('Matches translated museum photo names', () => {
  assert.equal(
    matchesNearbyPhoto(
      'Karatay M\u00fczesi',
      'File:Konya Karatay Ceramics Museum 2507.jpg',
    ),
    true,
  );
});

test('Rejects unrelated nearby museum photos', () => {
  assert.equal(
    matchesNearbyPhoto(
      'Karatay M\u00fczesi',
      'File:Konya Archaeological Museum.jpg',
    ),
    false,
  );
});

test('Rejects generic names and paintings', () => {
  assert.equal(
    matchesNearbyPhoto(
      'Museum',
      'File:Konya Museum.jpg',
    ),
    false,
  );

  assert.equal(
    matchesNearbyPhoto(
      'Karatay Museum',
      'File:Karatay Museum painting.jpg',
    ),
    false,
  );
});

test('Completes descriptions using verified Wikidata IDs', async () => {
  const result = await completePlaceMedia(
    {
      wikipedia: null,
      wikidata: 'Q123',
      wikimediaCommons: null,
      description: null as string | null,
      photoUrl: 'existing-photo',
      descriptionLicense: null as string | null,
    },
    {
      async getJson() {
        return {
          entities: {
            Q123: {
              id: 'Q123',
              descriptions: {
                tr: { value: 'Historical museum' },
              },
            },
          },
        };
      },
    },
  );

  assert.equal(result.description, 'Historical museum');
  assert.equal(result.descriptionLicense, 'CC0');
});

test('Finds licensed photos without Wikipedia references', async () => {
  const result = await completePlaceMedia(
    {
      name: 'Karatay Museum',
      latitude: 37.875,
      longitude: 32.493,
      wikipedia: null,
      wikidata: null,
      wikimediaCommons: null,
      description: null,
      photoUrl: null as string | null,
    },
    {
      async getJson(url: URL) {
        if (url.searchParams.get('list') === 'geosearch') {
          return {
            query: {
              geosearch: [
                {
                  title: 'File:Karatay Museum.jpg',
                  dist: 25,
                },
              ],
            },
          };
        }

        return {
          query: {
            pages: [
              {
                title: 'File:Karatay Museum.jpg',
                imageinfo: [
                  {
                    thumburl: 'https://upload.wikimedia.org/test.jpg',
                    descriptionurl: 'https://commons.wikimedia.org/wiki/File:Test.jpg',
                    mime: 'image/jpeg',
                    extmetadata: {
                      Artist: { value: 'Test author' },
                      LicenseShortName: { value: 'CC BY 4.0' },
                      LicenseUrl: {
                        value: 'https://creativecommons.org/licenses/by/4.0/',
                      },
                      Restrictions: { value: '' },
                    },
                  },
                ],
              },
            ],
          },
        };
      },
    },
  );

  assert.ok(result.photoUrl);
});
