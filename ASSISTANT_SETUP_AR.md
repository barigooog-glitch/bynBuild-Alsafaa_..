# تشغيل المساعد الذكي (مرة واحدة)

1. مفتاح Gemini: aistudio.google.com/apikey
2. Cloudflare: أنشئ حساباً، وافتح Workers & Pages مرة واحدة (يُنشئ عنوان workers.dev).
3. My Profile ← API Tokens ← Create Token ← قالب Edit Cloudflare Workers.
4. انسخ Account ID من صفحة Workers & Pages.
5. GitHub: Settings ← Secrets and variables ← Actions ← Secrets، وأضف:
   - GEMINI_API_KEY
   - CLOUDFLARE_API_TOKEN
   - CLOUDFLARE_ACCOUNT_ID
6. Actions ← Android release build ← Run workflow، ثم ثبّت APK الجديد.

لا تكتب هذه المفاتيح في أي ملف داخل المشروع.
