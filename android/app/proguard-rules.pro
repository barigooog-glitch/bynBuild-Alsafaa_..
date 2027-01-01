# WorkManager (تأتي مع مكتبة الإعلانات) ينشئ قاعدة بياناته بالانعكاس،
# وبدون هذه القاعدة يحذف R8 المُنشئ فينغلق التطبيق عند الفتح.
-keep class * extends androidx.room.RoomDatabase { void <init>(); }
