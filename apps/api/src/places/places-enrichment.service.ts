import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
    buildWikipediaGeoSearchUrl,
    findWikipediaReference,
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

export async function enrichPlace<
    T extends PlaceMediaInput,
>(
    place: T,
    client: JsonClient,
): Promise<T> {
    const result: T = { ...place };

    const attemptedArticles = new Set<string>();
    const attemptedImages = new Set<string>();

    async function getJson(
        url: URL | null,
    ): Promise<unknown> {
        if (!url) {
            return null;
        }

        try {
            return await client.getJson(url);
        } catch {
            return null;
        }
    }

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
        const photo = parseWikimediaResponse(data);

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
        const categoryUrl =
            buildWikimediaCategoryUrl(commonsReference);

        const data = await getJson(categoryUrl);

        let photo = parseWikimediaCategoryResponse(
            data,
            commonsReference,
        );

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
    !result.wikipedia &&
    !result.wikidata &&
    !result.wikimediaCommons &&
    result.name
  ) {
        const searchUrl =
            buildWikipediaGeoSearchUrl(
                result.latitude,
                result.longitude,
            );

        const searchData = await getJson(searchUrl);

        const reference = findWikipediaReference(
            searchData,
            result.name,
        );

        if (reference) {
            await tryArticle(reference);

            result.wikipedia = reference;
        }
    }

    return result;
}


@Injectable()
export class PlacesEnrichmentService {
    private readonly client: WikimediaClient;

    constructor(
        configService: ConfigService,
    ) {
        const contact =
            configService.get<string>(
                'WIKIMEDIA_CONTACT',
            ) ?? '';

        this.client = new WikimediaClient(contact);
    }

    enrich<T extends PlaceMediaInput>(
        place: T,
    ): Promise<T> {
        return enrichPlace(place, this.client);
    }
}
