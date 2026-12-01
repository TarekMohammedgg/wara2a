# Wara2a Privacy Policy

Last updated: 2026-12-01

Wara2a ("the app") helps you photograph purchase invoices, extract their details, and search them later. This policy explains what data the app handles and where it goes.

## Data stored on your device
- Invoice photos, extracted invoice details (merchant, date, totals, items, warranty), search index data, and app settings are stored only in the app's private storage on your device.
- Your OpenRouter key (created when you connect your OpenRouter account, or pasted manually) is stored in the device's encrypted secure storage.
- Android Auto Backup is disabled, so this data is not copied to cloud backups.
- The developer has no server and cannot access this data.

## Data sent off your device
Cloud processing is **off by default**. Only after you connect your OpenRouter account (or enter your own OpenRouter key) and turn on "Allow cloud processing" in Settings, the app sends:
- **Invoice photos** to OpenRouter (https://openrouter.ai), which forwards them to Google's Gemini model to extract invoice details.
- **Invoice text and search queries** to OpenRouter, which forwards them to OpenAI's embedding model to enable meaning-based search.
- When you connect OpenRouter, the sign-in result passes through a static page (tarekmohammedgg.github.io/wara2a/oauth/callback.html) that only redirects back to the app. The one-time code it carries cannot be used without a secret that never leaves your device.

All requests use encrypted HTTPS connections and are billed to your own OpenRouter account. Their handling is governed by the OpenRouter privacy policy (https://openrouter.ai/privacy) and the policies of the model providers. You can stop all transfers at any time by turning off cloud processing or disconnecting your OpenRouter account in Settings.

## What the app does not do
- No Wara2a account. Connecting OpenRouter signs you in on openrouter.ai in your browser; the app never sees your OpenRouter password.
- No advertising, analytics, or tracking SDKs.
- No sale or sharing of your data with third parties beyond the processing described above.

## Permissions
- **Camera** (through the system camera) and **photo picker**: to capture or choose invoice images.
- **Internet**: only for the optional cloud processing above.

## Deleting your data
Delete an invoice inside the app to remove it and its photo, or uninstall the app to remove all data.

## Children
The app is not directed at children under 13.

## Contact
Questions about this policy: tarekmohammedgg@gmail.com
