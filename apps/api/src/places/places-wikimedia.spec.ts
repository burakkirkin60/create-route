/// <reference types="node" />

import { strict as assert } from 'node:assert';
import { test } from 'node:test';

import {
    buildWikimediaUrl,
    parseWikimediaResponse,
    buildWikimediaCategoryUrl,
    parseWikimediaCategoryResponse,
    buildWikimediaSubcategoryUrl,
    parseWikimediaSubcategories,
} from './places-wikimedia.js';

function createMetadata() {
    return {
        Artist: {
            value: '<a href="/wiki/User:Bgag">Bernard Gagnon</a>',
        },
        LicenseShortName: {
            value: 'CC BY-SA 3.0',
        },
        LicenseUrl: {
            value: 'https://creativecommons.org/licenses/by-sa/3.0',
        },
        Restrictions: {
            value: '',
        },
    };
}

function createImageInfo(
    overrides: Record<string, unknown> = {},
) {
    return {
        thumburl:
            'https://thumb.wikimedia.org/test/Ankara_Castle.jpg',

        descriptionurl:
            'https://commons.wikimedia.org/wiki/File:Ankara_Castle.jpg',

        mime: 'image/jpeg',

        extmetadata: createMetadata(),

        ...overrides,
    };
}

function createResponse(
    imageInfo = createImageInfo(),
) {
    return {
        query: {
            pages: [
                {
                    title: 'File:Ankara Castle.jpg',
                    imageinfo: [imageInfo],
                },
            ],
        },
    };
}

test('Builds correct Wikimedia API URL', () => {
    const url = buildWikimediaUrl('Ankara_Castle.jpg');

    assert.ok(url);

    assert.equal(
        url.origin,
        'https://commons.wikimedia.org',
    );

    assert.equal(
        url.pathname,
        '/w/api.php',
    );

    assert.equal(
        url.searchParams.get('titles'),
        'File:Ankara_Castle.jpg',
    );

    assert.equal(
        url.searchParams.get('prop'),
        'imageinfo',
    );

    assert.equal(
        url.searchParams.get('iiurlwidth'),
        '500',
    );
});

test('Handles existing File prefix', () => {
    const url = buildWikimediaUrl(
        'File:Ankara_Castle.jpg',
    );

    assert.ok(url);

    assert.equal(
        url.searchParams.get('titles'),
        'File:Ankara_Castle.jpg',
    );
});

test('Rejects invalid file names', () => {
    for (const fileName of [
        null,
        '',
        '   ',
        'File:',
        'first.jpg|second.jpg',
    ]) {
        assert.equal(
            buildWikimediaUrl(fileName),
            null,
        );
    }
});

test('Parses valid Wikimedia photo information', () => {
    const result = parseWikimediaResponse(
        createResponse(),
    );

    assert.ok(result);

    assert.equal(
        result.title,
        'File:Ankara Castle.jpg',
    );

    assert.equal(
        result.photoAuthor,
        'Bernard Gagnon',
    );

    assert.equal(
        result.photoLicense,
        'CC BY-SA 3.0',
    );

    assert.equal(
        result.photoLicenseUrl,
        'https://creativecommons.org/licenses/by-sa/3.0',
    );

    assert.ok(result.photoUrl);
    assert.ok(result.photoSourceUrl);
});

test('Accepts both official Wikimedia image hosts', () => {
    const hosts = [
        'upload.wikimedia.org',
        'thumb.wikimedia.org',
    ];

    for (const host of hosts) {
        const result = parseWikimediaResponse(
            createResponse(
                createImageInfo({
                    thumburl: `https://${host}/test.jpg`,
                }),
            ),
        );

        assert.ok(result);
    }
});

test('Rejects untrusted or insecure image URLs', () => {
    const urls = [
        'https://example.com/test.jpg',
        'http://upload.wikimedia.org/test.jpg',
        'https://upload.wikimedia.org.example.com/test.jpg',
        'https://user:password@upload.wikimedia.org/test.jpg',
        'https://upload.wikimedia.org:8443/test.jpg',
        'not-a-url',
    ];

    for (const thumburl of urls) {
        assert.equal(
            parseWikimediaResponse(
                createResponse(
                    createImageInfo({ thumburl }),
                ),
            ),
            null,
        );
    }
});

test('Rejects untrusted source URLs', () => {
    const result = parseWikimediaResponse(
        createResponse(
            createImageInfo({
                descriptionurl:
                    'https://example.com/file.jpg',
            }),
        ),
    );

    assert.equal(result, null);
});

test('Accepts supported image formats', () => {
    const formats = [
        'image/jpeg',
        'image/png',
        'image/webp',
    ];

    for (const mime of formats) {
        assert.ok(
            parseWikimediaResponse(
                createResponse(
                    createImageInfo({ mime }),
                ),
            ),
        );
    }
});

test('Rejects unsupported image formats', () => {
    const formats = [
        'image/svg+xml',
        'application/pdf',
        'video/mp4',
    ];

    for (const mime of formats) {
        assert.equal(
            parseWikimediaResponse(
                createResponse(
                    createImageInfo({ mime }),
                ),
            ),
            null,
        );
    }
});

test('Rejects photos without license information', () => {
    const result = parseWikimediaResponse(
        createResponse(
            createImageInfo({
                extmetadata: {
                    Artist: {
                        value: 'Photographer',
                    },
                },
            }),
        ),
    );

    assert.equal(result, null);
});

test('Rejects photos without author information', () => {
    const metadata = createMetadata();

    metadata.Artist.value = '';

    const result = parseWikimediaResponse(
        createResponse(
            createImageInfo({
                extmetadata: metadata,
            }),
        ),
    );

    assert.equal(result, null);
});

test('Rejects unsupported licenses', () => {
    const licenses = [
        'https://creativecommons.org/licenses/by-nc/4.0/',
        'https://creativecommons.org/licenses/by-nd/4.0/',
        'https://example.com/licenses/by/4.0/',
    ];

    for (const licenseUrl of licenses) {
        const metadata = createMetadata();

        metadata.LicenseUrl.value = licenseUrl;

        assert.equal(
            parseWikimediaResponse(
                createResponse(
                    createImageInfo({
                        extmetadata: metadata,
                    }),
                ),
            ),
            null,
        );
    }
});

test('Rejects photos with additional restrictions', () => {
    const metadata = createMetadata();

    metadata.Restrictions.value = 'Additional restriction';

    const result = parseWikimediaResponse(
        createResponse(
            createImageInfo({
                extmetadata: metadata,
            }),
        ),
    );

    assert.equal(result, null);
});

test('Removes HTML from photographer attribution', () => {
    const metadata = createMetadata();

    metadata.Artist.value =
        '<b>Bernard Gagnon</b> &amp; Contributors';

    const result = parseWikimediaResponse(
        createResponse(
            createImageInfo({
                extmetadata: metadata,
            }),
        ),
    );

    assert.ok(result);

    assert.equal(
        result.photoAuthor,
        'Bernard Gagnon & Contributors',
    );
});

test('Handles missing and malformed responses', () => {
    const responses = [
        null,
        {},
        [],
        { query: null },
        { query: { pages: [] } },
        {
            query: {
                pages: [
                    {
                        missing: true,
                    },
                ],
            },
        },
        {
            query: {
                pages: [
                    {
                        title: 'File:Test.jpg',
                        imageinfo: [],
                    },
                ],
            },
        },
    ];

    for (const response of responses) {
        assert.equal(
            parseWikimediaResponse(response),
            null,
        );
    }
});

test('Accepts Free Art License photos', () => {
    const metadata = createMetadata();

    metadata.LicenseShortName.value = 'FAL';

    metadata.LicenseUrl.value =
        'http://artlibre.org/licence/lal/en';

    const result = parseWikimediaResponse(
        createResponse(
            createImageInfo({
                extmetadata: metadata,
            }),
        ),
    );

    assert.ok(result);

    assert.equal(result.photoLicense, 'FAL');

    assert.equal(
        result.photoLicenseUrl,
        'https://artlibre.org/licence/lal/en/',
    );
});

test('Rejects fake Free Art License URLs', () => {
    const metadata = createMetadata();

    metadata.LicenseShortName.value = 'FAL';

    metadata.LicenseUrl.value =
        'https://artlibre.org.example.com/licence/lal/en/';

    const result = parseWikimediaResponse(
        createResponse(
            createImageInfo({
                extmetadata: metadata,
            }),
        ),
    );

    assert.equal(result, null);
});

const TEST_CATEGORY =
  'Category:Ethnography Museum of Ankara';

test('Builds correct Wikimedia category API URL', () => {
  const url = buildWikimediaCategoryUrl(TEST_CATEGORY);

  assert.ok(url);

  assert.equal(
    url.origin,
    'https://commons.wikimedia.org',
  );

  assert.equal(
    url.searchParams.get('generator'),
    'categorymembers',
  );

  assert.equal(
    url.searchParams.get('gcmtitle'),
    TEST_CATEGORY,
  );

  assert.equal(url.searchParams.get('gcmtype'), 'file');
  assert.equal(url.searchParams.get('gcmlimit'), '12');
});

test('Rejects invalid Wikimedia category references', () => {
  for (const reference of [
    null,
    '',
    'Category:',
    'File:Ankara.jpg',
    'Category:Ankara|Konya',
    'Category:' + 'a'.repeat(513),
  ]) {
    assert.equal(
      buildWikimediaCategoryUrl(reference),
      null,
    );
  }
});

test('Selects relevant licensed category photos', () => {
  const response = {
    query: {
      pages: [
        {
          title: 'File:Ankara Ethnography Museum.jpg',
          imageinfo: [createImageInfo()],
        },
      ],
    },
  };

  const result = parseWikimediaCategoryResponse(
    response,
    TEST_CATEGORY,
  );

  assert.ok(result);
  assert.ok(result.photoUrl);
  assert.ok(result.photoLicense);
});

test('Rejects unrelated category photos', () => {
  const response = {
    query: {
      pages: [
        {
          title: 'File:Unrelated painting.jpg',
          imageinfo: [createImageInfo()],
        },
      ],
    },
  };

  assert.equal(
    parseWikimediaCategoryResponse(
      response,
      TEST_CATEGORY,
    ),
    null,
  );
});

test('Rejects category photos with unsupported licenses', () => {
  const metadata = createMetadata();

  metadata.LicenseUrl.value =
    'https://creativecommons.org/licenses/by-nc/4.0/';

  const response = {
    query: {
      pages: [
        {
          title: 'File:Ankara Ethnography Museum.jpg',
          imageinfo: [
            createImageInfo({
              extmetadata: metadata,
            }),
          ],
        },
      ],
    },
  };

  assert.equal(
    parseWikimediaCategoryResponse(
      response,
      TEST_CATEGORY,
    ),
    null,
  );
});

test('Builds correct Wikimedia subcategory API URL', () => {
  const url =
    buildWikimediaSubcategoryUrl(TEST_CATEGORY);

  assert.ok(url);

  assert.equal(
    url.searchParams.get('list'),
    'categorymembers',
  );

  assert.equal(
    url.searchParams.get('cmtitle'),
    TEST_CATEGORY,
  );

  assert.equal(url.searchParams.get('cmtype'), 'subcat');
  assert.equal(url.searchParams.get('cmlimit'), '20');
});

test('Selects relevant exterior subcategories', () => {
  const exterior =
    'Category:Exterior of the Ethnography Museum of Ankara';

  const response = {
    query: {
      categorymembers: [
        {
          ns: 14,
          title: exterior,
        },
        {
          ns: 14,
          title: 'Category:Interior of the Ethnography Museum of Ankara',
        },
        {
          ns: 14,
          title: 'Category:Exterior of another museum',
        },
        {
          ns: 14,
          title: 'Category:Collections of the Ethnography Museum of Ankara',
        },
        {
          ns: 14,
          title: exterior,
        },
      ],
    },
  };

  assert.deepEqual(
    parseWikimediaSubcategories(
      response,
      TEST_CATEGORY,
    ),
    [exterior],
  );
});

test('Handles missing and malformed category responses', () => {
  for (const response of [
    null,
    {},
    [],
    { query: null },
    { query: { pages: [] } },
    { query: { categorymembers: [] } },
  ]) {
    assert.equal(
      parseWikimediaCategoryResponse(
        response,
        TEST_CATEGORY,
      ),
      null,
    );

    assert.deepEqual(
      parseWikimediaSubcategories(
        response,
        TEST_CATEGORY,
      ),
      [],
    );
  }
});

test('Accepts CC0 1.0 photos', () => {
  const metadata = createMetadata();

  metadata.LicenseShortName.value = 'CC0';

  metadata.LicenseUrl.value =
    'https://creativecommons.org/publicdomain/zero/1.0/';

  const result = parseWikimediaResponse(
    createResponse(
      createImageInfo({
        extmetadata: metadata,
      }),
    ),
  );

  assert.ok(result);
  assert.equal(result.photoLicense, 'CC0');

  assert.equal(
    result.photoLicenseUrl,
    'https://creativecommons.org/publicdomain/zero/1.0/',
  );
});

test('Rejects fake CC0 license URLs', () => {
  const metadata = createMetadata();

  metadata.LicenseShortName.value = 'CC0';

  metadata.LicenseUrl.value =
    'https://creativecommons.org.example.com/publicdomain/zero/1.0/';

  assert.equal(
    parseWikimediaResponse(
      createResponse(
        createImageInfo({
          extmetadata: metadata,
        }),
      ),
    ),
    null,
  );
});

test('Rejects unverified public domain claims', () => {
  const metadata = createMetadata();

  metadata.LicenseShortName.value = 'Public domain';
  metadata.LicenseUrl.value = '';

  assert.equal(
    parseWikimediaResponse(
      createResponse(
        createImageInfo({
          extmetadata: metadata,
        }),
      ),
    ),
    null,
  );
});

test('Matches compact category photo filenames', () => {
  const response = {
    query: {
      pages: [
        {
          title: 'File:KonyaSeljukPalace.jpg',
          imageinfo: [createImageInfo()],
        },
      ],
    },
  };

  const result = parseWikimediaCategoryResponse(
    response,
    'Category:Ruins of the Seljuk palace in Konya',
  );

  assert.ok(result);
  assert.ok(result.photoLicense);
});

test('Rejects decorative artifacts instead of place photos', () => {
  const response = {
    query: {
      pages: [
        {
          title: 'File:Decoration from the Seljuk Palace Konya.jpg',
          imageinfo: [createImageInfo()],
        },
      ],
    },
  };

  assert.equal(
    parseWikimediaCategoryResponse(
      response,
      'Category:Ruins of the Seljuk palace in Konya',
    ),
    null,
  );
});
