import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../l10n/app_localizations.dart';

class LocaleProvider extends ChangeNotifier {
  AppLocaleMode _mode = AppLocaleMode.auto;

  AppLocaleMode get mode => _mode;

  Locale? get locale {
    switch (_mode) {
      case AppLocaleMode.auto:
        return null;
      case AppLocaleMode.english:
        return const Locale('en');
      case AppLocaleMode.romanUrdu:
        return const Locale('ur');
    }
  }

  LocaleProvider() {
    _loadMode();
  }

  Future<void> _loadMode() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.kLocaleModeKey) ?? 'auto';
    _mode = switch (raw) {
      'en' => AppLocaleMode.english,
      'ur' => AppLocaleMode.romanUrdu,
      _ => AppLocaleMode.auto,
    };
    notifyListeners();
  }

  Future<void> setMode(AppLocaleMode mode) async {
    _mode = mode;
    final prefs = await SharedPreferences.getInstance();
    final stored = switch (mode) {
      AppLocaleMode.auto => 'auto',
      AppLocaleMode.english => 'en',
      AppLocaleMode.romanUrdu => 'ur',
    };
    await prefs.setString(AppConstants.kLocaleModeKey, stored);
    notifyListeners();
  }
}
