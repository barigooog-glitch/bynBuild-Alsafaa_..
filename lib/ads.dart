import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'app_links.dart';

/// الإعلانات: موافقة الخصوصية أولاً، ثم تهيئة AdMob.
class Ads {
  /// يصبح true عندما يُسمح بطلب الإعلانات وتكتمل التهيئة.
  static final ready = ValueNotifier<bool>(false);
  static bool _asked = false;
  static bool _starting = false;

  static void init() {
    if (_asked) return;
    _asked = true;
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) => _start()),
      (_) => _start(), // دون إنترنت: تُستعمل الموافقة السابقة إن وُجدت.
    );
  }

  static Future<void> _start() async {
    if (_starting) return;
    if (!await ConsentInformation.instance.canRequestAds()) return;
    _starting = true;
    // إعلانات مناسبة للعموم فقط.
    await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(maxAdContentRating: MaxAdContentRating.g));
    await MobileAds.instance.initialize();
    ready.value = true;
  }

  static Future<bool> privacyOptionsRequired() async =>
      await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
      PrivacyOptionsRequirementStatus.required;

  static Future<void> showPrivacyOptions() =>
      ConsentForm.showPrivacyOptionsForm((_) => _start());
}

/// شريط إعلاني 320×50. لا يأخذ أي مساحة ما لم يصل الإعلان.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    Ads.ready.addListener(_load);
    _load();
  }

  void _load() {
    if (!Ads.ready.value || _ad != null) return;
    _ad = BannerAd(
      adUnitId: admobBannerId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) {
          // فشل التجديد التلقائي يُبقي الإعلان المعروض.
          if (_loaded) return;
          ad.dispose();
          _ad = null;
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    Ads.ready.removeListener(_load);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: SizedBox(
        height: ad.size.height.toDouble(),
        child: Center(
          child: SizedBox(
            width: ad.size.width.toDouble(),
            height: ad.size.height.toDouble(),
            child: AdWidget(ad: ad),
          ),
        ),
      ),
    );
  }
}
