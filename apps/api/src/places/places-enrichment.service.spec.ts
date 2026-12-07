/// <reference types="node" />

import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import { enrichPlace } from './places-enrichment.service.js';

import type {
    RoutePlaceRecommendation,
} from './places.types.js';

function createPlace(
    overrides: Partial<RoutePlaceRecommendation> = {},
): RoutePlaceRecommendation {
    return {
        id: 'test-place',
        name: 'Ankara Kalesi',
        latitude: 39.9415,
        longitude: 32.8654,
        category: 'historical',
        categories: [],
        address: 'Ankara',
        description: null,
        photoUrl: null,
        wikipedia: null,
        wikidata: null,
        wikimediaCommons: null,
        attribution: null,
        sourceLicense: null,
        sourceUrl: null,
        distanceFromRouteMeters: 250,
        distanceFromStartMeters: 15000,
        ...overrides,
    };
}

function createWikipediaResponse(
    language = 'tr',
) {
    return {
        query: {
            rightsinfo: {
                text: 'CC BY-SA 4.0',
                url: 'https://creativecommons.org/licenses/by-sa/4.0/',
            },
            pages: [
                {
                    title: 'Ankara Kalesi',
                    fullurl:
                        `https://${language}.wikipedia.org/wiki/Ankara_Kalesi`,

                    extract: 'Test description',
                    pageimage: 'Ankara_Castle.jpg',
                },
            ],
        },
    };
}

function createWikimediaResponse(
    licenseUrl =
        'https://creativecommons.org/licenses/by-sa/3.0/',
) {
    return {
        query: {
            pages: [
                {
                    title: 'File:Ankara Castle.jpg',

                    imageinfo: [
                        {
                            thumburl:
                                'https://thumb.wikimedia.org/test.jpg',

                            descriptionurl:
                                'https://commons.wikimedia.org/wiki/File:Ankara_Castle.jpg',

                            mime: 'image/jpeg',

                            extmetadata: {
                                Artist: {
                                    value: 'Test Photographer',
                                },
                                LicenseShortName: {
                                    value: 'CC BY-SA 3.0',
                                },
                                LicenseUrl: {
                                    value: licenseUrl,
                                },
                                Restrictions: {
                                    value: '',
                                },
                            },
                        },
                    ],
                },
            ],
        },
    };
}

function createWikidataResponse(
    includeTurkish = true,
) {
    return {
        entities: {
            Q206225: {
                id: 'Q206225',

                sitelinks: {
                    ...(includeTurkish
                        ? {
                            trwiki: {
                                title: 'Ankara Kalesi',
                            },
                        }
                        : {}),

                    enwiki: {
                        title: 'Ankara Castle',
                    },
                },

                claims: {
                    P18: [
                        {
                            rank: 'normal',
                            mainsnak: {
                                snaktype: 'value',
                                datavalue: {
                                    value: 'Ankara Castle.jpg',
                                },
                            },
                        },
                    ],
                },
            },
        },
    };
}

function createClient(
    handler: (url: URL) => unknown = url => {
        switch (url.hostname) {
            case 'tr.wikipedia.org':
                return createWikipediaResponse('tr');

            case 'en.wikipedia.org':
                return createWikipediaResponse('en');

            case 'commons.wikimedia.org':
                return createWikimediaResponse();

            case 'www.wikidata.org':
                return createWikidataResponse();

            default:
                throw new Error('Unexpected API host');
        }
    },
) {
    const calls: URL[] = [];

    return {
        calls,

        async getJson(url: URL): Promise<unknown> {
            calls.push(url);

            return handler(url);
        },
    };
}

test('Enriches places using direct Wikipedia references', async () => {
    const client = createClient();

    const place = createPlace({
        wikipedia: 'tr:Ankara Kalesi',
    });

    const result = await enrichPlace(place, client);

    assert.equal(result.description, 'Test description');
    assert.equal(result.descriptionLanguage, 'tr');
    assert.ok(result.descriptionLicense);
    assert.ok(result.descriptionSourceUrl);

    assert.equal(
        result.photoUrl,
        'https://thumb.wikimedia.org/test.jpg',
    );

    assert.equal(
        result.photoAuthor,
        'Test Photographer',
    );

    assert.ok(result.photoLicense);
    assert.ok(result.photoLicenseUrl);
    assert.ok(result.photoSourceUrl);

    assert.equal(client.calls.length, 2);
});

test('Enriches places using Wikidata references', async () => {
    const client = createClient();

    const result = await enrichPlace(
        createPlace({
            wikidata: 'Q206225',
        }),
        client,
    );

    assert.ok(result.description);
    assert.ok(result.photoUrl);
    assert.equal(result.descriptionLanguage, 'tr');

    assert.equal(
        client.calls[0].hostname,
        'www.wikidata.org',
    );

    assert.equal(client.calls.length, 3);
});

test('Preserves original place and route information', async () => {
    const client = createClient();

    const place = createPlace({
        wikipedia: 'tr:Ankara Kalesi',
    });

    const original = { ...place };

    const result = await enrichPlace(place, client);

    assert.deepEqual(place, original);

    assert.notEqual(result, place);

    assert.equal(result.id, place.id);
    assert.equal(result.name, place.name);
    assert.equal(result.latitude, place.latitude);
    assert.equal(result.longitude, place.longitude);
    assert.equal(result.category, place.category);

    assert.equal(
        result.distanceFromRouteMeters,
        250,
    );

    assert.equal(
        result.distanceFromStartMeters,
        15000,
    );
});

test('Preserves original data when geographic search finds no match', async () => {
    const place = createPlace({
        wikipedia: null,
        wikidata: null,
        wikimediaCommons: null,
    });

    const calls: URL[] = [];

    const client = {
        async getJson(url: URL) {
            calls.push(url);

            return {
                query: {
                    geosearch: [],
                },
            };
        },
    };

    const result = await enrichPlace(place, client);

    assert.deepEqual(result, place);

    assert.equal(calls.length, 3);

    assert.equal(
        calls[0].searchParams.get('list'),
        'geosearch',
    );
});

test('Preserves place information during API failures', async () => {
    const client = createClient(() => {
        throw new Error('Network failure');
    });

    const place = createPlace({
        wikipedia: 'tr:Ankara Kalesi',
        wikidata: 'Q206225',
    });

    const result = await enrichPlace(place, client);

    assert.deepEqual(result, place);
    assert.ok(client.calls.length > 0);
});

test('Uses English Wikipedia when Turkish content is unavailable', async () => {
    const client = createClient(url => {
        switch (url.hostname) {
            case 'www.wikidata.org':
                return createWikidataResponse(false);

            case 'en.wikipedia.org':
                return createWikipediaResponse('en');

            case 'commons.wikimedia.org':
                return createWikimediaResponse();

            default:
                return null;
        }
    });

    const result = await enrichPlace(
        createPlace({
            wikidata: 'Q206225',
        }),
        client,
    );

    assert.ok(result.description);
    assert.ok(result.photoUrl);
    assert.equal(result.descriptionLanguage, 'en');
});

test('Preserves description when photo license is unsupported', async () => {
    const client = createClient(url => {
        if (url.hostname === 'tr.wikipedia.org') {
            return createWikipediaResponse();
        }

        return createWikimediaResponse(
            'https://creativecommons.org/licenses/by-nc/4.0/',
        );
    });

    const result = await enrichPlace(
        createPlace({
            wikipedia: 'tr:Ankara Kalesi',
        }),
        client,
    );

    assert.ok(result.description);
    assert.equal(result.photoUrl, null);
});

test('Uses direct Wikimedia file references', async () => {
    const client = createClient();

    const result = await enrichPlace(
        createPlace({
            wikimediaCommons: 'File:Ankara Castle.jpg',
        }),
        client,
    );

    assert.ok(result.photoUrl);
    assert.equal(result.description, null);
    assert.equal(client.calls.length, 4);
});

test('Skips unnecessary requests for enriched places', async () => {
    const client = createClient();

    const place = createPlace({
        description: 'Existing description',
        photoUrl: 'https://thumb.wikimedia.org/test.jpg',
        wikipedia: 'tr:Ankara Kalesi',
        wikidata: 'Q206225',
    });

    const result = await enrichPlace(place, client);

    assert.deepEqual(result, place);
    assert.equal(client.calls.length, 0);
});

test('Finds licensed photos through exterior subcategories', async () => {
    const category =
        'Category:Ethnography Museum of Ankara';

    const exterior =
        'Category:Exterior of the Ethnography Museum of Ankara';

    const client = createClient(url => {
        if (
            url.searchParams.get('list') === 'categorymembers'
        ) {
            return {
                query: {
                    categorymembers: [
                        {
                            ns: 14,
                            title: exterior,
                        },
                    ],
                },
            };
        }

        const requestedCategory =
            url.searchParams.get('gcmtitle');

        if (requestedCategory === category) {
            return {
                query: {
                    pages: [],
                },
            };
        }

        if (requestedCategory === exterior) {
            const response = createWikimediaResponse();

            response.query.pages[0].title =
                'File:Ankara Ethnography Museum.jpg';

            return response;
        }

        throw new Error('Unexpected API request');
    });

    const result = await enrichPlace(
        createPlace({
            wikimediaCommons: category,
        }),
        client,
    );

    assert.ok(result.photoUrl);
    assert.ok(result.photoLicense);
    assert.ok(result.photoAuthor);
    assert.equal(result.description, null);
    assert.equal(client.calls.length, 6);
});

test('Skips geographic search when coordinates are unavailable', async () => {
    const place = {
        wikipedia: null,
        wikidata: null,
        wikimediaCommons: null,
        description: null,
        photoUrl: null,
    };

    const calls: URL[] = [];

    const client = {
        async getJson(url: URL) {
            calls.push(url);

            return {};
        },
    };

    const result = await enrichPlace(place, client);

    assert.deepEqual(result, place);
    assert.equal(calls.length, 0);
});
test('Uses name search when geographic search finds no match', async () => {
  const client = createClient(url => {
    if (url.searchParams.get('list') === 'geosearch') {
      return {
        query: {
          geosearch: [],
        },
      };
    }

    if (url.searchParams.get('generator') === 'search') {
      return {
        query: {
          pages: [
            {
              ns: 0,
              title: 'Ankara Kalesi',
              coordinates: [
                { lat: 39.9415, lon: 32.8654 },
              ],
            },
          ],
        },
      };
    }

    if (url.hostname === 'tr.wikipedia.org') {
      return createWikipediaResponse();
    }

    if (url.hostname === 'commons.wikimedia.org') {
      return createWikimediaResponse();
    }

    return null;
  });

  const result = await enrichPlace(
    createPlace(),
    client,
  );

  assert.ok(result.description);
  assert.ok(result.photoUrl);
  assert.equal(result.wikipedia, 'tr:Ankara Kalesi');
  assert.equal(client.calls.length, 4);
});

test('Uses geographic fallback when an existing reference fails', async () => {
  const client = createClient(url => {
    if (url.searchParams.get('titles') === 'Invalid Article') {
      return {
        query: {
          pages: [
            { missing: true },
          ],
        },
      };
    }

    if (url.searchParams.get('list') === 'geosearch') {
      return {
        query: {
          geosearch: [
            {
              ns: 0,
              title: 'Ankara Kalesi',
              dist: 10,
            },
          ],
        },
      };
    }

    if (url.hostname === 'tr.wikipedia.org') {
      return createWikipediaResponse();
    }

    if (url.hostname === 'commons.wikimedia.org') {
      return createWikimediaResponse();
    }

    return null;
  });

  const result = await enrichPlace(
    createPlace({
      wikipedia: 'tr:Invalid Article',
    }),
    client,
  );

  assert.ok(result.description);
  assert.ok(result.photoUrl);
  assert.equal(client.calls.length, 4);
});

test('Discovers missing Wikidata references through name search', async () => {
  const client = createClient(url => {
    const action = url.searchParams.get('action');

    if (url.searchParams.get('list') === 'geosearch') {
      return { query: { geosearch: [] } };
    }

    if (url.searchParams.get('generator') === 'search') {
      return { query: { pages: [] } };
    }

    if (action === 'wbsearchentities') {
      return {
        search: [{ id: 'Q206225' }],
      };
    }

    if (action === 'wbgetentities') {
      const response = createWikidataResponse();
      const entity = response.entities.Q206225;

      return {
        entities: {
          Q206225: {
            ...entity,
            labels: {
              tr: { value: 'Ankara Kalesi' },
            },
            claims: {
              ...entity.claims,
              P625: [
                {
                  rank: 'normal',
                  mainsnak: {
                    snaktype: 'value',
                    datavalue: {
                      value: {
                        latitude: 39.9415,
                        longitude: 32.8654,
                        globe: 'http://www.wikidata.org/entity/Q2',
                      },
                    },
                  },
                },
              ],
            },
          },
        },
      };
    }

    if (url.hostname === 'tr.wikipedia.org') {
      return createWikipediaResponse();
    }

    if (url.hostname === 'commons.wikimedia.org') {
      return createWikimediaResponse();
    }

    return null;
  });

  const result = await enrichPlace(
    createPlace(),
    client,
  );

  assert.equal(result.wikidata, 'Q206225');
  assert.equal(result.wikipedia, 'tr:Ankara Kalesi');
  assert.ok(result.photoUrl);
  assert.ok(result.description);
  assert.equal(client.calls.length, 6);
});

test('Searches additional Commons category pages', async () => {
  const client = createClient(url => {
    if (
      url.searchParams.get('generator') === 'categorymembers'
    ) {
      if (!url.searchParams.has('gcmcontinue')) {
        return {
          continue: {
            gcmcontinue: 'next-page',
            continue: '-||',
          },
          query: {
            pages: [],
          },
        };
      }

      const response = createWikimediaResponse();

      response.query.pages[0].title =
        'File:KonyaSeljukPalace.jpg';

      return response;
    }

    return null;
  });

  const result = await enrichPlace(
    createPlace({
      wikimediaCommons:
        'Category:Ruins of the Seljuk palace in Konya',
    }),
    client,
  );

  assert.ok(result.photoUrl);
  assert.ok(result.photoLicense);

  assert.equal(
    client.calls.filter(url =>
      url.searchParams.get('generator') === 'categorymembers',
    ).length,
    2,
  );
});
