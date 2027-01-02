/// ضع روابطك الرسمية هنا؛ العنصر الفارغ لا يظهر في الإعدادات.
const contactEmail = 'abdbari20016@gmail.com';
const links = {
  'فيسبوك': '',
  'إنستغرام': 'https://www.instagram.com/velour.8',
  'يوتيوب': '',
  'موقعنا على الإنترنت': 'https://barigooog-glitch.github.io/al-safa-website/',
};
const appVersion = '1.49.1';

/// معرّف وحدة Banner. البناء بخيار TEST_ADS يستعمل وحدة Google التجريبية.
const admobBannerId = bool.fromEnvironment('TEST_ADS')
    ? 'ca-app-pub-3940256099942544/6300978111'
    : 'ca-app-pub-6635695997840218/6673361035';

/// مستودع GitHub الذي تُقرأ منه التحديثات (يجب أن يكون عاماً).
const updateRepo = String.fromEnvironment('UPDATE_REPO',
    defaultValue: 'barigooog-glitch/bynBuild-Alsafaa_..');
const storeUrl = 'https://play.google.com/store/apps/details?id=dz.alsafa.app';
