import 'l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app_settings.dart';
import 'extras.dart';
import 'home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar');
  await AppSettings.instance.load();
  runApp(const AlSafaApp());
}

class AlSafaApp extends StatelessWidget {
  const AlSafaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final seed = settings.classic ? Color(settings.seed) : Look.brown;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (_) => 'AL SAFA',
          locale: Locale(lang),
          supportedLocales: [for (final code in languages.keys) Locale(code)],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          themeMode: settings.themeMode,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(settings.fontScale)),
            child: child!,
          ),
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: seed).copyWith(
                primary: settings.classic ? null : seed,
                onPrimary: settings.classic ? null : Colors.white),
            scaffoldBackgroundColor:
                Color(settings.classic
                ? 0xfffff8ea
                : (Look.green ? 0xffeaf6ee : 0xffeaf4fb)),
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: seed,
              brightness: Brightness.dark,
            ).copyWith(
              surface: darkBackground,
              surfaceContainerLowest: darkBackground,
              surfaceContainerLow: darkSurface,
              surfaceContainer: darkSurface,
              surfaceContainerHigh: darkSurface,
            ),
            scaffoldBackgroundColor: darkBackground,
          ),
          home: const HomePage(),
        );
      },
    );
  }
}
