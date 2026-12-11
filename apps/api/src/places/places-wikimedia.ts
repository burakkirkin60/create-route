import type { MediaDiagnostics } from './places-media-diagnostics.js';

export interface WikimediaPhoto {
    title: string;
    photoUrl: string;
    photoAuthor: string;
    photoLicense: string;
    photoLicenseUrl: string;
    photoSourceUrl: string;
}

function asRecord(
    value: unknown,
): Record<string, unknown> | null {
    if (
        !value ||
        typeof value !== 'object' ||
        Array.isArray(value)
    ) {
        return null;
    }

    return value as Record<string, unknown>;
}

function readString(value: unknown): string | null {
    return typeof value === 'string'
        ? value.trim() || null
        : null;
}

function readMetadata(
    metadata: Record<string, unknown> | null,
    key: string,
): string | null {
    const item = asRecord(metadata?.[key]);

    return readString(item?.value);
}

function plainText(value: string): string {
    return value
        .replace(/<[^>]*>/g, '')
        .replace(/&amp;/g, '&')
        .replace(/&quot;/g, '"')
        .replace(/&#39;/g, "'")
        .replace(/&nbsp;/g, ' ')
        .replace(/\s+/g, ' ')
        .trim();
}

function isTrustedUrl(
    value: string,
    hostname: string,
): boolean {
    try {
        const url = new URL(value);

        return (
            url.protocol === 'https:' &&
            url.hostname === hostname &&
            !url.username &&
            !url.password &&
            !url.port
        );
    } catch {
        return false;
    }
}

function isSupportedLicense(value: string): boolean {
  if (
    value === 'https://artlibre.org/licence/lal/en/'
  ) {
    return true;
  }

  if (!isTrustedUrl(value, 'creativecommons.org')) {
    return false;
  }

  const url = new URL(value);

  if (
    /^\/publicdomain\/zero\/1\.0\/?$/
      .test(url.pathname)
  ) {
    return true;
  }

  return /^\/licenses\/(?:by|by-sa)\/(?:1\.0|2\.0|2\.5|3\.0|4\.0)(?:\/|$)/
    .test(url.pathname);
}

export function buildWikimediaUrl(
    fileName: string | null,
): URL | null {
    const name = fileName?.trim()
        .replace(/^File:/i, '')
        .trim();

    if (!name || name.includes('|')) {
        return null;
    }

    const url = new URL(
        'https://commons.wikimedia.org/w/api.php',
    );

    url.searchParams.set('action', 'query');
    url.searchParams.set('titles', `File:${name}`);
    url.searchParams.set('prop', 'imageinfo');
    url.searchParams.set('iiprop', 'url|extmetadata|mime');
    url.searchParams.set('iiurlwidth', '500');
    url.searchParams.set('iilimit', '1');

    url.searchParams.set(
        'iiextmetadatafilter',
        'Artist|Attribution|LicenseShortName|LicenseUrl|Restrictions',
    );

    url.searchParams.set('redirects', '1');
    url.searchParams.set('format', 'json');
    url.searchParams.set('formatversion', '2');

    return url;
}

export function parseWikimediaResponse(
    rawData: unknown,
    diagnostics?: MediaDiagnostics,
): WikimediaPhoto | null {
    const reject = (reason: string): null => { diagnostics?.count(`commons.${reason}`); return null; };
    diagnostics?.count('commons.photo_candidates');
    const data = asRecord(rawData);
    const query = asRecord(data?.query);

    if (!query || !Array.isArray(query.pages)) {
        return reject('no_page');
    }

    const page = asRecord(query.pages[0]);

    if (
        !page ||
        page.missing === true ||
        page.invalid === true ||
        !Array.isArray(page.imageinfo)
    ) {
        return reject('missing_imageinfo');
    }

    const info = asRecord(page.imageinfo[0]);

    if (!info) {
        return reject('missing_imageinfo');
    }

    const title = readString(page.title);
    const photoUrl = readString(info.thumburl);
    const photoSourceUrl = readString(info.descriptionurl);
    const mime = readString(info.mime);

    if (
        !title ||
        !photoUrl ||
        !photoSourceUrl ||
        !mime ||
        !['image/jpeg', 'image/png', 'image/webp'].includes(mime)
    ) {
        return reject('invalid_image_format_or_url');
    }

    if (
        (
            !isTrustedUrl(photoUrl, 'upload.wikimedia.org') &&
            !isTrustedUrl(photoUrl, 'thumb.wikimedia.org')
        ) ||
        !isTrustedUrl(photoSourceUrl, 'commons.wikimedia.org')
    ) {
        return reject('untrusted_url');
    }

    const metadata = asRecord(info.extmetadata);

    const artist = readMetadata(metadata, 'Artist');

    const attribution = readMetadata(
        metadata,
        'Attribution',
    );

    const photoLicense = readMetadata(
        metadata,
        'LicenseShortName',
    );

    const rawLicenseUrl = readMetadata(
        metadata,
        'LicenseUrl',
    );

    const photoLicenseUrl =
        photoLicense === 'FAL' &&
            [
                'http://artlibre.org/licence/lal/en',
                'http://artlibre.org/licence/lal/en/',
                'https://artlibre.org/licence/lal/en',
                'https://artlibre.org/licence/lal/en/',
            ].includes(rawLicenseUrl ?? '')
            ? 'https://artlibre.org/licence/lal/en/'
            : rawLicenseUrl;

    const restrictions = readMetadata(
        metadata,
        'Restrictions',
    );

    if (
        !artist ||
        !photoLicense ||
        !photoLicenseUrl ||
        restrictions ||
        !isSupportedLicense(photoLicenseUrl)
    ) {
        if (!artist) diagnostics?.count('commons.missing_artist');
        if (!photoLicense || !photoLicenseUrl) diagnostics?.count('commons.missing_license_metadata');
        if (restrictions) diagnostics?.count('commons.explicit_restrictions');
        if (photoLicenseUrl && !isSupportedLicense(photoLicenseUrl)) diagnostics?.count('commons.unsupported_license');
        return reject('license_or_attribution_rejected');
    }

    const photoAuthor = plainText(
        attribution
            ? `${artist} — ${attribution}`
            : artist,
    );

    if (!photoAuthor) {
        return reject('empty_author');
    }

    diagnostics?.count('commons.photo_accepted');
    return {
        title,
        photoUrl,
        photoAuthor,
        photoLicense,
        photoLicenseUrl,
        photoSourceUrl,
    };
}

export function buildWikimediaCategoryUrl(
    reference: string | null,
): URL | null {
    const category = reference?.trim();

    if (
        !category ||
        !/^Category:/i.test(category) ||
        !category.slice(9).trim() ||
        category.length > 512 ||
        /[\u0000-\u001f\u007f|]/.test(category)
    ) {
        return null;
    }

    const url = new URL(
        'https://commons.wikimedia.org/w/api.php',
    );

    url.searchParams.set('action', 'query');
    url.searchParams.set('generator', 'categorymembers');
    url.searchParams.set('gcmtitle', category);
    url.searchParams.set('gcmtype', 'file');
    url.searchParams.set('gcmlimit', '12');

    url.searchParams.set('prop', 'imageinfo');
    url.searchParams.set('iiprop', 'url|extmetadata|mime');
    url.searchParams.set('iiurlwidth', '500');
    url.searchParams.set('iilimit', '1');

    url.searchParams.set(
        'iiextmetadatafilter',
        'Artist|Attribution|LicenseShortName|LicenseUrl|Restrictions',
    );

    url.searchParams.set('format', 'json');
    url.searchParams.set('formatversion', '2');

    return url;
}

function normalizeCategoryWords(
    value: string,
): string[] {
    return value
        .normalize('NFKD')
        .toLowerCase()
        .replace(/\p{M}/gu, '')
        .replace(/ı/g, 'i')
        .split(/[^\p{L}\p{N}]+/u)
        .filter(word =>
            word.length > 2 &&
            !['the', 'and', 'for', 'ile', 'jpg', 'jpeg', 'png', 'webp']
                .includes(word),
        );
}

export function parseWikimediaCategoryResponse(
    rawData: unknown,
    reference: string,
    diagnostics?: MediaDiagnostics,
): WikimediaPhoto | null {
    const data = asRecord(rawData);
    const query = asRecord(data?.query);

    if (
        !query ||
        !Array.isArray(query.pages)
    ) {
        diagnostics?.count('commons.category_empty_or_invalid');
        return null;
    }

    const categoryWords = [
        ...new Set(
            normalizeCategoryWords(
                reference.replace(/^Category:/i, ''),
            ),
        ),
    ];

    if (categoryWords.length < 2) {
        return null;
    }

    for (const item of query.pages.slice(0, 12)) {
        diagnostics?.count('commons.category_candidates');
        const page = asRecord(item);
        const title = readString(page?.title);

        if (!title || !/^File:/i.test(title)) {
            continue;
        }

        const fileWords = normalizeCategoryWords(
            title.replace(/^File:/i, ''),
        );

        const excludedWords = [
          'map', 'drawing', 'diagram', 'plan',
          'decoration', 'coin', 'painting',
          'illustration', 'reconstruction',
        ];

        if (fileWords.some(word =>
          excludedWords.includes(word) &&
          !categoryWords.includes(word),
        )) {
          continue;
        }

        const exactMatch = categoryWords.every(
          word => fileWords.includes(word),
        );

        const coreWords = categoryWords.filter(word =>
          !['ruins', 'exterior', 'exteriors'].includes(word),
        );

        const compactTitle = fileWords.join('');

        const compactMatch =
          coreWords.length >= 3 &&
          coreWords.every(word =>
            word.length >= 4 &&
            compactTitle.includes(word),
          );

        const matches = exactMatch || compactMatch;

        if (!matches) {
            diagnostics?.count('commons.category_name_mismatch');
            continue;
        }

        const photo = parseWikimediaResponse({
            query: {
                pages: [item],
            },
        }, diagnostics);

        if (photo) {
            return photo;
        }
    }

    return null;
}
export function buildWikimediaSubcategoryUrl(
    reference: string | null,
): URL | null {
    const categoryUrl =
        buildWikimediaCategoryUrl(reference);

    if (!categoryUrl) {
        return null;
    }

    const url = new URL(
        'https://commons.wikimedia.org/w/api.php',
    );

    url.searchParams.set('action', 'query');
    url.searchParams.set('list', 'categorymembers');

    url.searchParams.set(
        'cmtitle',
        categoryUrl.searchParams.get('gcmtitle')!,
    );

    url.searchParams.set('cmtype', 'subcat');
    url.searchParams.set('cmlimit', '20');
    url.searchParams.set('format', 'json');
    url.searchParams.set('formatversion', '2');

    return url;
}

export function parseWikimediaSubcategories(
    rawData: unknown,
    parentReference: string,
): string[] {
    const data = asRecord(rawData);
    const query = asRecord(data?.query);

    if (
        !query ||
        !Array.isArray(query.categorymembers)
    ) {
        return [];
    }

    const parentWords = [
        ...new Set(
            normalizeCategoryWords(
                parentReference.replace(/^Category:/i, ''),
            ),
        ),
    ];

    if (parentWords.length < 2) {
        return [];
    }

    const categories = new Set<string>();

    for (const item of query.categorymembers.slice(0, 20)) {
        const category = asRecord(item);
        const title = readString(category?.title);

        if (
            !title ||
            category?.ns !== 14 ||
            !buildWikimediaCategoryUrl(title)
        ) {
            continue;
        }

        const words = normalizeCategoryWords(
            title.replace(/^Category:/i, ''),
        );

        if (
            !words.includes('exterior') &&
            !words.includes('exteriors')
        ) {
            continue;
        }

        const subjectWords = [
            ...new Set(
                words.filter(word =>
                    word !== 'exterior' &&
                    word !== 'exteriors',
                ),
            ),
        ];

        if (
            subjectWords.length !== parentWords.length ||
            !parentWords.every(word =>
                subjectWords.includes(word),
            )
        ) {
            continue;
        }

        categories.add(title);
    }

    return Array.from(categories).slice(0, 2);
}

export function nextWikimediaCategoryPage(
  currentUrl: URL,
  rawData: unknown,
): URL | null {
  const data = asRecord(rawData);
  const continuation = asRecord(data?.continue);

  const token = readString(
    continuation?.gcmcontinue,
  );

  const generalToken = readString(
    continuation?.continue,
  );

  if (
    !token ||
    token.length > 1024 ||
    (generalToken && generalToken.length > 1024)
  ) {
    return null;
  }

  const url = new URL(currentUrl.toString());

  url.searchParams.set('gcmcontinue', token);

  if (generalToken) {
    url.searchParams.set('continue', generalToken);
  }

  return url;
}
