# Wara2a Privacy Policy

Last updated: 2026-10-09

Wara2a ("the app") helps you photograph purchase invoices, extract their details, and search them later. This policy explains what data the app handles and where it goes.

## Data stored on your device
- Invoice photos, extracted invoice details (merchant, date, totals, items, warranty), search index data, and app settings are stored only in the app's private storage on your device.
- Your OpenRouter API key is stored in the device's encrypted secure storage.
- Android Auto Backup is disabled, so this data is not copied to cloud backups.
- The developer has no server and cannot access this data.

## Data sent off your device
Cloud processing is **off by default**. Only after you enter your own OpenRouter API key and turn on "Allow cloud processing" in Settings, the app sends:
- **Invoice photos** to OpenRouter (https://openrouter.ai), which forwards them to Google's Gemini model to extract invoice details.
- **Invoice text and search queries** to OpenRouter, which forwards them to OpenAI's embedding model to enable meaning-based search.

All requests use encrypted HTTPS connections and are billed to your own OpenRouter account. Their handling is governed by the OpenRouter privacy policy (https://openrouter.ai/privacy) and the policies of the model providers. You can stop all transfers at any time by turning off cloud processing or removing the API key.

## What the app does not do
- No account or sign-in.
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
Questions about this policy: SUPPORT_EMAIL_HERE
