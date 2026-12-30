# تفعيل المساعد الذكي

لا تكتب أي مفتاح في هذا الملف أو في ملفات المشروع أو في أي محادثة.

## 1. مفتاح Gemini
- افتح aistudio.google.com/apikey
- احذف أي مفتاح سبق أن أرسلته أو نشرته.
- اضغط Create API key وانسخ المفتاح الجديد.

## 2. Cloudflare
- افتح dash.cloudflare.com وأنشئ حساباً.
- ادخل Workers & Pages وانسخ Account ID.
- من My Profile ثم API Tokens اضغط Create Token، واختر Edit Cloudflare Workers.

## 3. GitHub
ارفع ملفات المشروع (النسخة 1.14.0 بعد فك الضغط).
ثم: Settings ← Secrets and variables ← Actions ← New repository secret

| الاسم | القيمة |
|---|---|
| GEMINI_API_KEY | مفتاح Gemini الجديد |
| CLOUDFLARE_ACCOUNT_ID | رقم الحساب |
| CLOUDFLARE_API_TOKEN | رمز Cloudflare |

## ملف النشر
إذا لم يظهر مجلد .github بعد الرفع: Add file ← Create new file،
واكتب الاسم .github/workflows/android-release.yml
ثم الصق محتوى الملف android-release.yml.txt الموجود في المشروع

## 4. التشغيل
- Actions ← Android release build ← Run workflow
- بعد العلامة الخضراء نزّل al-safa-release-apk وثبّت التطبيق.
- اسأل المساعد: ما هي أركان الوضوء؟

إذا ظهر خطأ، انسخ نصه (دون المفاتيح) وأرسله للمساعدة.
