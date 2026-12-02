const MAX_TEXT_LENGTH = 10000;
const LANGUAGE_CODES = new Set(['en', 'fr', 'ar', 'dz']);
const DEEPL_API_URL = 'https://api-free.deepl.com/v2/translate';
const RETRY_DELAYS_MS = [250, 500];

module.exports = async function handler(req, res) {
  res.setHeader('Cache-Control', 'no-store');

  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return res.status(405).json({ message: 'Method not allowed.' });
  }

  const { text, sourceLanguage, targetLanguage } = req.body ?? {};
  if (
    typeof text !== 'string' ||
    !text.trim() ||
    text.length > MAX_TEXT_LENGTH ||
    typeof sourceLanguage !== 'string' ||
    typeof targetLanguage !== 'string' ||
    !['auto', ...LANGUAGE_CODES].includes(sourceLanguage) ||
    !LANGUAGE_CODES.has(targetLanguage)
  ) {
    return res.status(400).json({
      message: 'Provide text (up to 10000 characters) and supported languages.',
    });
  }

  const apiKey = process.env.DEEPL_API_KEY;
  if (!apiKey) {
    return res.status(500).json({
      message: 'The translation service is not configured.',
    });
  }

  const source = sourceLanguage === 'auto'
    ? undefined
    : deeplLanguageCode(sourceLanguage);
  const target = deeplLanguageCode(targetLanguage);

  try {
    let upstreamResponse;
    for (let attempt = 0; attempt <= RETRY_DELAYS_MS.length; attempt++) {
      upstreamResponse = await fetch(DEEPL_API_URL, {
        method: 'POST',
        headers: {
          'Authorization': `DeepL-Auth-Key ${apiKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          text: [text.trim()],
          target_lang: target,
          ...(source ? { source_lang: source } : {}),
        }),
        signal: AbortSignal.timeout(8000),
      });

      const shouldRetry =
        (upstreamResponse.status === 429 || upstreamResponse.status >= 500) &&
        attempt < RETRY_DELAYS_MS.length;
      if (!shouldRetry) break;

      await new Promise((resolve) => setTimeout(resolve, RETRY_DELAYS_MS[attempt]));
    }

    const traceId = upstreamResponse.headers.get('X-Trace-ID');
    if (traceId) console.info('DeepL trace ID:', traceId);

    if (!upstreamResponse.ok) {
      if (upstreamResponse.status === 456) {
        return res.status(429).json({
          message: 'The DeepL API Free monthly usage limit has been reached.',
        });
      }

      if (upstreamResponse.status === 429 || upstreamResponse.status >= 500) {
        return res.status(503).json({
          message: 'DeepL is temporarily unavailable. Please try again.',
        });
      }

      if (upstreamResponse.status === 401 || upstreamResponse.status === 403) {
        console.error('DeepL rejected the configured API key.');
        return res.status(500).json({
          message: 'The translation service is not configured correctly.',
        });
      }

      return res.status(400).json({
        message: 'DeepL could not process this language selection or text.',
      });
    }

    const payload = await upstreamResponse.json();
    const translation = payload?.translations?.[0];
    if (typeof translation?.text !== 'string') {
      return res.status(502).json({
        message: 'The translation provider returned an invalid response.',
      });
    }

    return res.status(200).json({
      translatedText: translation.text,
      detectedLanguage:
        translation.detected_source_language?.toLowerCase().split('-')[0] ??
        source?.toLowerCase() ??
        'auto',
    });
  } catch (error) {
    console.error('Translation provider request could not be completed:', error);
    return res.status(502).json({
      message: 'Could not reach the translation provider.',
    });
  }
};

function deeplLanguageCode(languageCode) {
  if (languageCode === 'dz') return 'AR';
  return languageCode.toUpperCase();
}
