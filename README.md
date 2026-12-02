# GroupLingo

GroupLingo helps users translate copied or shared messages and voice notes.
The application uses Flutter, Material 3, Riverpod, and Android native
integration.

## Project structure

- `lib/main.dart` - application entry point
- `lib/app.dart` - root application widget
- `lib/core/` - shared constants, theme, services, utilities, and widgets
- `lib/features/` - feature-based application modules
- `api/translate.js` - Vercel HTTPS translation endpoint

## Deploy the DeepL translation API to Vercel

1. Create a DeepL API Free account and copy its API authentication key.
2. Import this repository into Vercel and deploy it. Vercel serves
   `api/translate.js` at `/api/translate`.
3. Add `DEEPL_API_KEY` as a Vercel environment variable, then
   redeploy.
4. Run GroupLingo with the deployed endpoint:

   ```powershell
   flutter run --dart-define=TRANSLATION_API_URL=https://YOUR-DEPLOYMENT.vercel.app/api/translate
   ```

   Include the same `--dart-define` when building a release APK.

The function validates input and keeps the DeepL key server-side. It uses
DeepL API Free at `api-free.deepl.com`; it is not authenticated, so add
authentication and rate limiting before distributing the app publicly. Darja
is mapped to Arabic because DeepL does not provide a separate Darja language.

Run API unit tests with `node --test test/vercel_translation_api.test.cjs`.
