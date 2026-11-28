import 'package:flutter/material.dart';
import 'services/storage_service.dart';
import 'providers/app_state.dart';
import 'providers/theme_provider.dart';
import 'providers/locale_provider.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = StorageService();
  await storage.init();
  final appState = AppState(storage);
  final themeProvider = ThemeProvider(storage);
  final localeProvider = LocaleProvider(storage);
  appState.startPolling();
  runApp(AgriSenseApp(
    storage: storage,
    appState: appState,
    themeProvider: themeProvider,
    localeProvider: localeProvider,
  ));
}