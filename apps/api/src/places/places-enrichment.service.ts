import type { OsmDescription } from './places-osm-description.js';
import { IndependentPhotoProvider } from './places-openverse-extra.js';
import { extraPlaceMedia } from './places-media-extra.js';
import { MediaDiagnostics } from './places-media-diagnostics.js';
import { completePlaceMedia } from './places-media-fallback.js';
import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
    buildWikipediaGeoSearchUrl,
    findWikipediaReference,
    buildWikipediaNameSearchUrl,
    findWikipediaNameReference,
} from './places-wikipedia-search.js';
import type {
    PlaceMediaInput,
} from './places.types.js';
import {
    WikimediaClient,
} from './places-wikimedia-client.js';

import {
    buildWikipediaUrl,
    parseWikipediaReference,
    parseWikipediaResponse,
} from './places-wikipedia.js';

import {
    buildWikidataUrl,
    parseWikidataResponse,
    buildWikidataNameSearchUrl,
    buildWikidataCandidatesUrl,
    findWikidataPlace,
} from './places-wikidata.js';

import {
    buildWikimediaUrl,
    parseWikimediaResponse,
    buildWikimediaCategoryUrl,
    parseWikimediaCategoryResponse,
    buildWikimediaSubcategoryUrl,
    parseWikimediaSubcategories,
} from './places-wikimedia.js';

type JsonClient = Pick<WikimediaClient, 'getJson'>;

function nextCommonsPage(
  currentUrl: URL,
  rawData: unknown,
): URL | null {
  const data = rawData as {
    continue?: {
      gcmcontinue?: unknown;
      continue?: unknown;
    };
  } | null;

  const token = data?.continue?.gcmcontinue;
  const generalToken = data?.continue?.continue;

  if (
    typeof token !== 'string' ||
    !token ||
    token.length > 1024
  ) {
    return null;
  }

  const url = new URL(currentUrl.toString());

  url.searchParams.set('gcmcontinue', token);

  if (
    typeof generalToken === 'string' &&
    generalToken.length <= 1024
  ) {
    url.searchParams.set('continue', generalToken);
  }

  return url;
}

export async function enrichPlace<
    T extends PlaceMediaInput,
>(
    place: T,
    client: JsonClient,
    diagnostics = new MediaDiagnostics(),
): Promise<T> {
    const result: T = { ...place };

    const attemptedArticles = new Set<string>();
    const attemptedImages = new Set<string>();

    const getJson = (url: URL | null) => diagnostics.getJson(url, client);

    async function tryPhoto(
        fileName: string | null,
    ): Promise<void> {
        if (result.photoUrl || !fileName) {
            return;
        }

        const url = buildWikimediaUrl(fileName);

        if (!url) {
            return;
        }

        const key = url.toString();

        if (attemptedImages.has(key)) {
            return;
        }

        attemptedImages.add(key);

        const data = await getJson(url);
        const photo = parseWikimediaResponse(data, diagnostics);

        if (!photo) {
            return;
        }

        result.photoUrl = photo.photoUrl;
        result.photoAuthor = photo.photoAuthor;
        result.photoLicense = photo.photoLicense;

        result.photoLicenseUrl =
            photo.photoLicenseUrl;

        result.photoSourceUrl =
            photo.photoSourceUrl;
    }

    async function tryArticle(
        reference: string | null,
    ): Promise<void> {
        if (result.description && result.photoUrl) {
            return;
        }

        const parsed =
            parseWikipediaReference(reference);

        if (
            !parsed ||
            parsed.title.includes('|')
        ) {
            return;
        }

        const url = buildWikipediaUrl(reference);

        if (!url) {
            return;
        }

        const key = url.toString();

        if (attemptedArticles.has(key)) {
            return;
        }

        attemptedArticles.add(key);

        const data = await getJson(url);

        const article = parseWikipediaResponse(
            data,
            parsed.language,
        );

        if (!article) {
            return;
        }

        if (
            !result.description &&
            article.description
        ) {
            result.description = article.description;

            result.descriptionSourceUrl =
                article.sourceUrl;

            result.descriptionLicense =
                article.license;

            result.descriptionLicenseUrl =
                article.licenseUrl;

            result.descriptionLanguage =
                article.language;
        }

        await tryPhoto(article.imageFileName);
    }

    if (result.description && result.photoUrl) {
        return result;
    }

    const directReference =
        parseWikipediaReference(place.wikipedia);

    if (directReference?.language === 'tr') {
        await tryArticle(place.wikipedia);
    }

    const commonsReference =
        place.wikimediaCommons?.trim();

    if (
        commonsReference &&
        /^File:/i.test(commonsReference)
    ) {
        await tryPhoto(commonsReference);
    }

    if (result.description && result.photoUrl) {
        return result;
    }

    const wikidataUrl =
        buildWikidataUrl(place.wikidata);

    const wikidata = place.wikidata && wikidataUrl
        ? parseWikidataResponse(
            await getJson(wikidataUrl),
            place.wikidata,
        )
        : null;

    await tryArticle(
        wikidata?.turkishWikipedia ?? null,
    );

    await tryPhoto(
        wikidata?.imageFileName ?? null,
    );

    if (directReference?.language === 'en') {
        await tryArticle(place.wikipedia);
    }

    await tryArticle(
        wikidata?.englishWikipedia ?? null,
    );

    if (
        !result.photoUrl &&
        commonsReference &&
        /^Category:/i.test(commonsReference)
    ) {
        let categoryUrl =
          buildWikimediaCategoryUrl(commonsReference);

        let photo: ReturnType<
          typeof parseWikimediaCategoryResponse
        > = null;

        for (
          let page = 0;
          page < 4 && categoryUrl && !photo;
          page++
        ) {
          const data = await getJson(categoryUrl);

          photo = parseWikimediaCategoryResponse(
            data,
            commonsReference,
            diagnostics,
          );

          if (!photo) {
            categoryUrl = nextCommonsPage(
              categoryUrl,
              data,
            );
          }
        }

        if (!photo) {
            const subcategoryData = await getJson(
                buildWikimediaSubcategoryUrl(
                    commonsReference,
                ),
            );

            const subcategories =
                parseWikimediaSubcategories(
                    subcategoryData,
                    commonsReference,
                );

            for (const subcategory of subcategories) {
                const imageData = await getJson(
                    buildWikimediaCategoryUrl(subcategory),
                );

                photo = parseWikimediaCategoryResponse(
                    imageData,
                    commonsReference,
                    diagnostics,
                );

                if (photo) {
                    break;
                }
            }
        }

        if (photo) {
            result.photoUrl = photo.photoUrl;
            result.photoAuthor = photo.photoAuthor;
            result.photoLicense = photo.photoLicense;
            result.photoLicenseUrl = photo.photoLicenseUrl;
            result.photoSourceUrl = photo.photoSourceUrl;
        }
    }

    if (
        (!result.description || !result.photoUrl) &&
        result.name &&
        typeof result.latitude === 'number' &&
        typeof result.longitude === 'number'
    ) {
        const geoSearchUrl = buildWikipediaGeoSearchUrl(
            result.latitude,
            result.longitude,
        );

        if (geoSearchUrl) {
            const geoData = await getJson(geoSearchUrl);

            const geoReference = findWikipediaReference(
                geoData,
                result.name,
            );

            if (!geoReference) diagnostics.count('wikipedia.geo_no_unique_match');
            if (geoReference) {
                await tryArticle(geoReference);

                if (!result.wikipedia) {
                    result.wikipedia = geoReference;
                }
            }

            if (!result.description || !result.photoUrl) {
                const nameSearchUrl =
                    buildWikipediaNameSearchUrl(result.name);

                const nameData = await getJson(nameSearchUrl);

                const nameReference = findWikipediaNameReference(
                    nameData,
                    result.name,
                    result.latitude,
                    result.longitude,
                );

                if (!nameReference) diagnostics.count('wikipedia.name_no_unique_match');
                if (nameReference) {
                    await tryArticle(nameReference);

                    if (!result.wikipedia) {
                        result.wikipedia = nameReference;
                    }
                }
            }
        }
    }
    const { name, latitude, longitude } = result;

    if (
        (!result.description || !result.photoUrl) &&
        !buildWikidataUrl(result.wikidata) &&
        name &&
        typeof latitude === 'number' &&
        typeof longitude === 'number' &&
        buildWikipediaGeoSearchUrl(latitude, longitude)
    ) {
        const searchUrl = buildWikidataNameSearchUrl(name);
        const searchData = await getJson(searchUrl);

        const candidatesUrl =
            buildWikidataCandidatesUrl(searchData);

        const candidatesData = await getJson(candidatesUrl);

        const discoveredPlace = findWikidataPlace(
            candidatesData,
            name,
            latitude,
            longitude,
        );

        if (!discoveredPlace) diagnostics.count('wikidata.no_unique_match');
        if (discoveredPlace) {
            result.wikidata = discoveredPlace.id;

            await tryArticle(
                discoveredPlace.turkishWikipedia,
            );

            await tryPhoto(
                discoveredPlace.imageFileName,
            );

            await tryArticle(
                discoveredPlace.englishWikipedia,
            );

            if (!result.wikipedia) {
                result.wikipedia =
                    discoveredPlace.turkishWikipedia ??
                    discoveredPlace.englishWikipedia;
            }
        }
    }
    return result;
}


@Injectable()
export class PlacesEnrichmentService {
    private readonly client: WikimediaClient;
    private readonly logger = new Logger(PlacesEnrichmentService.name);
    private readonly extraEnabled: boolean;
    private readonly independent = new IndependentPhotoProvider();

    constructor(
        configService: ConfigService,
    ) {
        const contact =
            configService.get<string>(
                'WIKIMEDIA_CONTACT',
            ) ?? '';

        this.client = new WikimediaClient(contact);
        this.extraEnabled = configService.get<string>('PLACES_EXTRA_MEDIA') === 'true';
    }

    async enrich<T extends PlaceMediaInput>(
        place: T,
        context?: { description?: OsmDescription; locationHint?: string },
    ): Promise<T> {
        const diagnostics = new MediaDiagnostics();
        const enriched = await enrichPlace(place, this.client, diagnostics);
        let result = await completePlaceMedia(enriched, this.client, diagnostics);
        if (this.extraEnabled && (!result.photoUrl || !result.description)) {
            try { result = await extraPlaceMedia(result, this.client, diagnostics, context?.locationHint); }
            catch { diagnostics.count('extra.unexpected_error'); }
            if (!result.photoUrl) {
                try { result = await this.independent.enrich(result, diagnostics, context?.locationHint); }
                catch { diagnostics.count('openverse.unexpected_error'); }
            }
        }
        if (this.extraEnabled && !result.description && context?.description) {
            result = { ...result, ...context.description };
            diagnostics.count('osm.description_found');
        }
        diagnostics.count(result.photoUrl ? 'final.photo_found' : 'final.photo_missing');
        diagnostics.count(result.description ? 'final.description_found' : 'final.description_missing');
        diagnostics.count(this.extraEnabled ? 'extra.enabled' : 'extra.disabled');
        this.logger.log(JSON.stringify({ event: 'place_media_diagnostics', name: place.name, counts: diagnostics.snapshot() }));
        return result;
    }
}
