export interface WikipediaArticle {
  title: string;
  language: string;
  description: string | null;
  sourceUrl: string;
  license: string | null;
  licenseUrl: string | null;
  imageFileName: string | null;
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

function readString(
  value: unknown,
): string | null {
  return typeof value === 'string'
    ? value.trim() || null
    : null;
}

export function parseWikipediaReference(
  reference: string | null,
): { language: string; title: string } | null {
  if (!reference) {
    return null;
  }

  const separator = reference.indexOf(':');

  if (separator === -1) {
    return null;
  }

  const language = reference
    .slice(0, separator)
    .trim()
    .toLowerCase();

  const title = reference
    .slice(separator + 1)
    .trim();

  if (!['tr', 'en'].includes(language) || !title) {
    return null;
  }

  return { language, title };
}

export function buildWikipediaUrl(
  reference: string | null,
): URL | null {
  const parsed = parseWikipediaReference(reference);

  if (!parsed) {
    return null;
  }

  const url = new URL(
    `https://${parsed.language}.wikipedia.org/w/api.php`,
  );

  url.searchParams.set('action', 'query');

  url.searchParams.set(
    'prop',
    'extracts|pageimages|info|pageprops',
  );

  url.searchParams.set('titles', parsed.title);
  url.searchParams.set('exintro', '1');
  url.searchParams.set('explaintext', '1');
  url.searchParams.set('exchars', '350');

  url.searchParams.set('piprop', 'name');
  url.searchParams.set('pilicense', 'free');

  url.searchParams.set('inprop', 'url');
  url.searchParams.set('ppprop', 'disambiguation');

  url.searchParams.set('meta', 'siteinfo');
  url.searchParams.set('siprop', 'rightsinfo');

  url.searchParams.set('redirects', '1');
  url.searchParams.set('format', 'json');
  url.searchParams.set('formatversion', '2');

  return url;
}

export function parseWikipediaResponse(
  rawData: unknown,
  language: string,
): WikipediaArticle | null {
  const data = asRecord(rawData);
  const query = asRecord(data?.query);

  if (
    !query ||
    !Array.isArray(query.pages)
  ) {
    return null;
  }

  const page = asRecord(query.pages[0]);

  if (
    !page ||
    page.missing === true ||
    page.invalid === true
  ) {
    return null;
  }

  const pageProperties = asRecord(page.pageprops);

  if (
    pageProperties &&
    Object.hasOwn(pageProperties, 'disambiguation')
  ) {
    return null;
  }

  const title = readString(page.title);
  const sourceUrl = readString(page.fullurl);

  if (!title || !sourceUrl) {
    return null;
  }

  try {
    const parsedUrl = new URL(sourceUrl);

    if (
      parsedUrl.protocol !== 'https:' ||
      parsedUrl.hostname !== `${language}.wikipedia.org`
    ) {
      return null;
    }
  } catch {
    return null;
  }

  const rights = asRecord(query.rightsinfo);

  const license = readString(rights?.text);
  const licenseUrl = readString(rights?.url);

  return {
    title,
    language,

    description:
      license && licenseUrl
        ? readString(page.extract)
        : null,

    sourceUrl,
    license,
    licenseUrl,

    imageFileName: readString(page.pageimage),
  };
}
