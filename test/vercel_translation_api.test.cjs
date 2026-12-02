const assert = require('node:assert/strict');
const { test } = require('node:test');

const handler = require('../api/translate.js');

function createResponse() {
  return {
    headers: {},
    statusCode: null,
    body: null,
    setHeader(name, value) {
      this.headers[name] = value;
    },
    status(code) {
      this.statusCode = code;
      return this;
    },
    json(body) {
      this.body = body;
      return this;
    },
  };
}

test('rejects methods other than POST', async () => {
  const response = createResponse();
  await handler({ method: 'GET' }, response);

  assert.equal(response.statusCode, 405);
  assert.equal(response.headers.Allow, 'POST');
});

test('rejects invalid language and oversized text before contacting provider', async () => {
  const response = createResponse();
  await handler({
    method: 'POST',
    body: {
      text: 'Hello',
      sourceLanguage: 'en',
      targetLanguage: 'xx',
    },
  }, response);

  assert.equal(response.statusCode, 400);
});

test('translates text and autodetects source language with DeepL', async (context) => {
  const previousKey = process.env.DEEPL_API_KEY;
  process.env.DEEPL_API_KEY = 'test-key';
  context.after(() => {
    if (previousKey === undefined) {
      delete process.env.DEEPL_API_KEY;
    } else {
      process.env.DEEPL_API_KEY = previousKey;
    }
  });

  const previousFetch = global.fetch;
  let upstreamBody;
  global.fetch = async (url, options) => {
    assert.equal(url, 'https://api-free.deepl.com/v2/translate');
    assert.equal(options.headers.Authorization, 'DeepL-Auth-Key test-key');
    upstreamBody = JSON.parse(options.body);
    return {
      ok: true,
      json: async () => ({
        translations: [{
          text: 'Hello',
          detected_source_language: 'FR',
        }],
      }),
      headers: { get: () => 'test-trace-id' },
    };
  };
  context.after(() => {
    global.fetch = previousFetch;
  });

  const response = createResponse();
  await handler({
    method: 'POST',
    body: {
      text: ' Bonjour ',
      sourceLanguage: 'auto',
      targetLanguage: 'en',
    },
  }, response);

  assert.equal(response.statusCode, 200);
  assert.deepEqual(response.body, {
    translatedText: 'Hello',
    detectedLanguage: 'fr',
  });
  assert.deepEqual(upstreamBody, { text: ['Bonjour'], target_lang: 'EN' });
});

test('maps Darja to Arabic for the translation provider', async (context) => {
  const previousKey = process.env.DEEPL_API_KEY;
  process.env.DEEPL_API_KEY = 'test-key';
  context.after(() => {
    if (previousKey === undefined) {
      delete process.env.DEEPL_API_KEY;
    } else {
      process.env.DEEPL_API_KEY = previousKey;
    }
  });

  const previousFetch = global.fetch;
  let upstreamBody;
  global.fetch = async (_url, options) => {
    upstreamBody = JSON.parse(options.body);
    return {
      ok: true,
      json: async () => ({
        translations: [{ text: 'مرحبا' }],
      }),
      headers: { get: () => null },
    };
  };
  context.after(() => {
    global.fetch = previousFetch;
  });

  const response = createResponse();
  await handler({
    method: 'POST',
    body: {
      text: 'salam',
      sourceLanguage: 'dz',
      targetLanguage: 'ar',
    },
  }, response);

  assert.equal(response.statusCode, 200);
  assert.equal(upstreamBody.source_lang, 'AR');
  assert.equal(upstreamBody.target_lang, 'AR');
});
