import 'package:flutter/material.dart';
import '../core/l10n.dart';
import '../services/storage_service.dart';

class LocaleProvider extends ChangeNotifier {
  final StorageService storage;
  LocaleProvider(this.storage);

  Locale get locale {
    final code = storage.locale;
    return AppLocalizations.supportedLocales.firstWhere(
      (l) => l.languageCode == code,
      orElse: () => const Locale('en'),
    );
  }

  void setLocale(String code) {
    storage.locale = code;
    notifyListeners();
  }
}