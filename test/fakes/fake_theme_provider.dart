import 'package:flutter/material.dart';
import 'package:smartdoc_ai/providers/theme_provider.dart';

class FakeThemeProvider extends ChangeNotifier implements ThemeProvider {
  FakeThemeProvider({ThemeMode mode = ThemeMode.light}) : _themeMode = mode;

  ThemeMode _themeMode;

  @override
  ThemeMode get themeMode => _themeMode;

  @override
  bool get isDark => _themeMode == ThemeMode.dark;

  @override
  Future<void> toggleTheme() async {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }
}
