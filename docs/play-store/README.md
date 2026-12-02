# Google Play release kit

Everything needed to publish Wara2a (`com.tarek.wara2a`) on Google Play.

## 1. Create the upload key (once, on your machine)

```powershell
keytool -genkey -v -keystore android/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then create `android/key.properties` (git-ignored):

```properties
storePassword=<password you chose>
keyPassword=<password you chose>
keyAlias=upload
storeFile=upload-keystore.jks
```

Back up the `.jks` file and passwords somewhere safe. With Play App Signing enabled, a lost upload key can be reset through Play support, but it takes days.

For CI-built releases, add the same values as repository secrets: `ANDROID_KEYSTORE_BASE64` (`base64 -w0 android/upload-keystore.jks`), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD`, `ANDROID_KEY_ALIAS`.

## 2. Build the bundle

```powershell
flutter build appbundle --release --build-number=<next number>
```

Output: `build/app/outputs/bundle/release/app-release.aab`. Every upload needs a higher build number than the last one.

## 3. Play Console checklist

| Item | Value |
| --- | --- |
| App name | Wara2a - ورقة |
| Default language | Arabic (ar), add English (en-US) translation |
| Category | Productivity (or Finance) |
| App icon | `docs/play-store/icon-512.png` |
| Feature graphic | en: `docs/play-store/feature-graphic-1024x500.png`, ar: `docs/play-store/feature-graphic-ar-1024x500.png` |
| Phone screenshots | `docs/play-store/screenshots-ar/` (5 × 1080×1920, synthetic test invoices only) |
| Privacy policy URL | https://tarekmohammedgg.github.io/wara2a/privacy.html |
| Ads | No ads |
| Content rating | Questionnaire: utility app, no user-to-user content |
| Target audience | 18+ |
| App access | "Some functionality is restricted": invoice reading needs an OpenRouter key. Paste a low-limit reviewer key into the instructions (never commit it here). |

## 4. Store listing text

**Short description (ar, ≤80):** صوّر فواتيرك واحفظ بياناتها وابحث عنها بسهولة بالعربية والإنجليزية.

**Short description (en, ≤80):** Snap invoices, extract their details, and find them fast in Arabic or English.

**Full description (ar):**

ورقة بتحفظ كل فواتير مشترياتك في مكان واحد على جهازك.

• صوّر الفاتورة بالكاميرا أو اخترها من المعرض.
• الذكاء الاصطناعي يستخرج اسم التاجر والتاريخ والإجمالي والمنتجات ومدة الضمان.
• راجع البيانات وعدّلها قبل الحفظ.
• تذكير بإشعار قبل انتهاء الضمان، وتختار أنت موعده.
• ابحث بالاسم أو المبلغ أو التاريخ أو الضمان، أو اكتب وصفاً عادياً للفاتورة.
• واجهة عربية وإنجليزية، ووضع فاتح وداكن.

الخصوصية أولاً: الفواتير والصور تُحفظ على جهازك فقط. المعالجة السحابية اختيارية وتعمل بمفتاح OpenRouter الخاص بك بعد موافقتك.

**Full description (en):**

Wara2a keeps every purchase invoice in one place on your phone.

• Capture an invoice with the camera or pick it from your gallery.
• AI extracts the merchant, date, total, line items, and warranty period.
• Review and edit everything before saving.
• Get a reminder before a warranty ends, at the lead time you choose.
• Search by name, amount, date, or warranty, or just describe the invoice.
• Arabic and English interface, light and dark themes.

Privacy first: invoices and photos stay on your device. Cloud processing is optional and runs with your own OpenRouter API key after you opt in.

## 5. Data safety form

| Data type | Collected | Shared | Optional | Purpose |
| --- | --- | --- | --- | --- |
| Photos | Yes | No (service provider) | Yes | App functionality |
| Purchase history (invoice text) | Yes | No (service provider) | Yes | App functionality |
| In-app search history | Yes | No (service provider) | Yes | App functionality |

- Data is encrypted in transit: **Yes**.
- Users can request deletion: **Yes**, by deleting invoices in the app or uninstalling. The developer stores nothing on a server.
- No account creation, no location, no contacts, no device IDs.

## 6. Release path

1. Create the app in Play Console and enable Play App Signing.
2. Upload the `.aab` to **Internal testing** first and install it from the Play link.
3. New personal developer accounts must run a **closed test with at least 12 testers for 14 days** before production access is granted.
4. Promote to Production.
