# الخادم (يُلصق في Cloudflare ولا يدخل في APK)

1. Workers & Pages ← al-safa-ai ← Edit code
2. الصق محتوى worker.js كاملاً ثم Deploy.
3. Settings ← Variables and Secrets ← GEMINI_API_KEY (نوع Secret، مفتاح جديد).
4. افتح https://al-safa-ai.abdbari20016.workers.dev/health
   المطلوب: "version":2 و "hasKey":true

لا تكتب المفتاح في أي ملف.
