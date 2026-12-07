/// <reference types="node" />

import { strict as assert } from 'node:assert';
import { test } from 'node:test';
import { BadRequestException } from '@nestjs/common';

import {
  validatePlaceMediaRequest,
} from './places-media-request.js';

test('Accepts valid media references', () => {
  const result = validatePlaceMediaRequest({
    wikipedia: 'tr:Ankara Kalesi',
    wikidata: 'Q206225',
    wikimediaCommons: 'File:Ankara Castle.jpg',
  });

  assert.equal(
    result.wikipedia,
    'tr:Ankara Kalesi',
  );

  assert.equal(result.wikidata, 'Q206225');

  assert.equal(
    result.wikimediaCommons,
    'File:Ankara Castle.jpg',
  );

  assert.equal(result.description, null);
  assert.equal(result.photoUrl, null);
});

test('Handles missing optional references', () => {
  const result = validatePlaceMediaRequest({});

  assert.equal(result.wikipedia, null);
  assert.equal(result.wikidata, null);
  assert.equal(result.wikimediaCommons, null);
});

test('Trims whitespace from references', () => {
  const result = validatePlaceMediaRequest({
    wikipedia: '  tr:Ankara Kalesi  ',
    wikidata: '  Q206225  ',
    wikimediaCommons: '   ',
  });

  assert.equal(
    result.wikipedia,
    'tr:Ankara Kalesi',
  );

  assert.equal(result.wikidata, 'Q206225');
  assert.equal(result.wikimediaCommons, null);
});

test('Rejects invalid request bodies', () => {
  for (const payload of [
    null,
    undefined,
    [],
    'invalid',
    123,
    true,
  ]) {
    assert.throws(
      () => validatePlaceMediaRequest(payload),
      BadRequestException,
    );
  }
});

test('Rejects non-string references', () => {
  for (const field of [
    'wikipedia',
    'wikidata',
    'wikimediaCommons',
  ]) {
    for (const value of [123, true, {}, []]) {
      assert.throws(
        () => validatePlaceMediaRequest({
          [field]: value,
        }),
        BadRequestException,
      );
    }
  }
});

test('Rejects unsafe or oversized references', () => {
  const references = [
    'tr:Ankara|Konya',
    'tr:Ankara\nKonya',
    'tr:Ankara\u0000',
    'a'.repeat(513),
  ];

  for (const wikipedia of references) {
    assert.throws(
      () => validatePlaceMediaRequest({
        wikipedia,
      }),
      BadRequestException,
    );
  }
});

test('Ignores user-provided media and license information', () => {
  const result = validatePlaceMediaRequest({
    wikidata: 'Q206225',

    description: 'Fake description',
    descriptionSourceUrl: 'https://example.com',
    descriptionLicense: 'Fake license',
    descriptionLicenseUrl: 'https://example.com',
    descriptionLanguage: 'tr',

    photoUrl: 'https://example.com/fake.jpg',
    photoAuthor: 'Fake author',
    photoLicense: 'Fake license',
    photoLicenseUrl: 'https://example.com',
    photoSourceUrl: 'https://example.com',
  });

  assert.equal(result.wikidata, 'Q206225');

  assert.equal(result.description, null);
  assert.equal(result.descriptionSourceUrl, null);
  assert.equal(result.descriptionLicense, null);
  assert.equal(result.descriptionLicenseUrl, null);
  assert.equal(result.descriptionLanguage, null);

  assert.equal(result.photoUrl, null);
  assert.equal(result.photoAuthor, null);
  assert.equal(result.photoLicense, null);
  assert.equal(result.photoLicenseUrl, null);
  assert.equal(result.photoSourceUrl, null);
});

test('Accepts optional Geoapify place ID', () => {
  const result = validatePlaceMediaRequest({
    id: 'test-place',
  });

  assert.equal(result.id, 'test-place');
});

test('Rejects invalid Geoapify place IDs in media requests', () => {
  for (const id of [
    'invalid|id',
    'https://example.com',
    'a'.repeat(513),
    123,
  ]) {
    assert.throws(
      () => validatePlaceMediaRequest({ id }),
      BadRequestException,
    );
  }
});
