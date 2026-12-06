export interface WikidataPlace {
  id: string;
  turkishWikipedia: string | null;
  englishWikipedia: string | null;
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

function readString(value: unknown): string | null {
  return typeof value === 'string'
    ? value.trim() || null
    : null;
}

export function isValidWikidataId(
  id: string | null,
): id is string {
  return (
    typeof id === 'string' &&
    /^Q[1-9][0-9]*$/.test(id)
  );
}

export function buildWikidataUrl(
  id: string | null,
): URL | null {
  if (!isValidWikidataId(id)) {
    return null;
  }

  const url = new URL(
    'https://www.wikidata.org/w/api.php',
  );

  url.searchParams.set('action', 'wbgetentities');
  url.searchParams.set('ids', id);
  url.searchParams.set('props', 'sitelinks|claims');
  url.searchParams.set('sitefilter', 'trwiki|enwiki');
  url.searchParams.set('format', 'json');

  return url;
}

function readWikipediaReference(
  sitelinks: Record<string, unknown> | null,
  language: 'tr' | 'en',
): string | null {
  const link = asRecord(
    sitelinks?.[`${language}wiki`],
  );

  const title = readString(link?.title);

  return title && !title.includes('|')
    ? `${language}:${title}`
    : null;
}

function readImageFileName(
  claims: Record<string, unknown> | null,
): string | null {
  const images = claims?.P18;

  if (!Array.isArray(images)) {
    return null;
  }

  let normalImage: string | null = null;

  for (const item of images) {
    const statement = asRecord(item);

    if (
      !statement ||
      !['preferred', 'normal'].includes(
        String(statement.rank),
      )
    ) {
      continue;
    }

    const snak = asRecord(statement.mainsnak);

    if (snak?.snaktype !== 'value') {
      continue;
    }

    const dataValue = asRecord(snak.datavalue);
    const fileName = readString(dataValue?.value);

    if (
      !fileName ||
      fileName.includes('|')
    ) {
      continue;
    }

    if (statement.rank === 'preferred') {
      return fileName;
    }

    normalImage ??= fileName;
  }

  return normalImage;
}

export function parseWikidataResponse(
  rawData: unknown,
  id: string,
): WikidataPlace | null {
  if (!isValidWikidataId(id)) {
    return null;
  }

  const data = asRecord(rawData);
  const entities = asRecord(data?.entities);
  const entity = asRecord(entities?.[id]);

  if (
    !entity ||
    Object.hasOwn(entity, 'missing') ||
    entity.id !== id
  ) {
    return null;
  }

  const sitelinks = asRecord(entity.sitelinks);
  const claims = asRecord(entity.claims);

  return {
    id,

    turkishWikipedia: readWikipediaReference(
      sitelinks,
      'tr',
    ),

    englishWikipedia: readWikipediaReference(
      sitelinks,
      'en',
    ),

    imageFileName: readImageFileName(claims),
  };
}
