import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide user preferences: language and the "Dark Studio" theme.
class AppSettings extends ChangeNotifier {
  static const _languageKey = 'profile_language';
  static const _darkModeKey = 'profile_dark_mode';
  Locale _locale = const Locale('es');
  bool _darkStudio = false;

  /// First-run onboarding (kept in memory: shown once per app launch).
  bool onboardingCompleted = false;

  Locale get locale => _locale;
  bool get darkStudio => _darkStudio;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _locale = Locale(prefs.getString(_languageKey) ?? _locale.languageCode);
    _darkStudio = prefs.getBool(_darkModeKey) ?? _darkStudio;
    notifyListeners();
  }

  void setLocale(Locale locale) {
    if (locale == _locale) {
      return;
    }
    _locale = locale;
    unawaited(
      SharedPreferences.getInstance().then(
        (prefs) => prefs.setString(_languageKey, locale.languageCode),
      ),
    );
    notifyListeners();
  }

  void setDarkStudio(bool enabled) {
    if (enabled == _darkStudio) {
      return;
    }
    _darkStudio = enabled;
    unawaited(
      SharedPreferences.getInstance().then(
        (prefs) => prefs.setBool(_darkModeKey, enabled),
      ),
    );
    notifyListeners();
  }
}
