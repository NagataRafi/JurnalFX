import 'package:flutter/material.dart';

import '../services/local_storage.dart';

/// App-wide display preferences (theme, number formatting, PIN lock),
/// persisted via [LocalStorage].
class SettingsProvider extends ChangeNotifier {
  final LocalStorage storage;

  SettingsProvider(this.storage)
      : _themeMode = storage.themeMode,
        _numberLocale = storage.numberLocale,
        _pinLockEnabled = storage.pinLockEnabled;

  String _themeMode; // 'dark' | 'light'
  String _numberLocale; // 'id' | 'us'
  bool _pinLockEnabled;

  ThemeMode get themeMode => _themeMode == 'light' ? ThemeMode.light : ThemeMode.dark;
  bool get isDark => _themeMode == 'dark';
  String get numberLocale => _numberLocale;
  bool get pinLockEnabled => _pinLockEnabled;

  Future<void> toggleTheme(bool dark) async {
    _themeMode = dark ? 'dark' : 'light';
    await storage.setThemeMode(_themeMode);
    notifyListeners();
  }

  Future<void> setNumberLocale(String locale) async {
    _numberLocale = locale;
    await storage.setNumberLocale(locale);
    notifyListeners();
  }

  Future<void> setPinLockEnabled(bool enabled) async {
    _pinLockEnabled = enabled;
    await storage.setPinLockEnabled(enabled);
    notifyListeners();
  }
}
