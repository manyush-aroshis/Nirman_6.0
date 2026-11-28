import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'core/l10n.dart';
import 'core/theme.dart';
import 'providers/app_state.dart';
import 'providers/theme_provider.dart';
import 'providers/locale_provider.dart';
import 'services/storage_service.dart';
import 'screens/splash_screen.dart';

class AgriSenseApp extends StatelessWidget {
  final StorageService storage;
  final AppState appState;
  final ThemeProvider themeProvider;
  final LocaleProvider localeProvider;

  const AgriSenseApp({
    super.key,
    required this.storage,
    required this.appState,
    required this.themeProvider,
    required this.localeProvider,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appState),
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider.value(value: localeProvider),
        Provider.value(value: storage),
      ],
      child: Consumer2<ThemeProvider, LocaleProvider>(
        builder: (context, tp, lp, _) => MaterialApp(
          title: 'AgriSense',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: tp.themeMode,
          locale: lp.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const SplashScreen(),
        ),
      ),
    );
  }
}