import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguageOption {
  system,
  english,
  hindi,
  spanish,
  tamil,
}

enum AppAiLanguageOption {
  auto,
  english,
  hindi,
  spanish,
  tamil,
}

enum AppThemeOption {
  system,
  light,
  dark,
}

class AppLocaleController extends ChangeNotifier {
  static const _storageKey = 'app_language_option';
  static const _aiStorageKey = 'app_ai_language_option';
  static const _themeStorageKey = 'app_theme_option';

  AppLanguageOption _option = AppLanguageOption.english;
  AppAiLanguageOption _aiOption = AppAiLanguageOption.english;
  AppThemeOption _themeOption = AppThemeOption.system;

  AppLanguageOption get option => _option;
  AppAiLanguageOption get aiOption => _aiOption;
  AppThemeOption get themeOption => _themeOption;

  Locale? get locale {
    switch (_option) {
      case AppLanguageOption.system:
        return null;
      case AppLanguageOption.english:
        return const Locale('en');
      case AppLanguageOption.hindi:
        return const Locale('hi');
      case AppLanguageOption.spanish:
        return const Locale('es');
      case AppLanguageOption.tamil:
        return const Locale('ta');
    }
  }

  Locale get effectiveLocale {
    return locale ?? PlatformDispatcher.instance.locale;
  }

  String get preferredLanguageCode => effectiveLocale.languageCode;

  String? get preferredAiLanguageCode {
    switch (_aiOption) {
      case AppAiLanguageOption.auto:
        return null;
      case AppAiLanguageOption.english:
        return 'en';
      case AppAiLanguageOption.hindi:
        return 'hi';
      case AppAiLanguageOption.spanish:
        return 'es';
      case AppAiLanguageOption.tamil:
        return 'ta';
    }
  }

  String get effectiveSpeechLocale {
    return switch (_aiOption) {
      AppAiLanguageOption.english => 'en-US',
      AppAiLanguageOption.hindi => 'hi-IN',
      AppAiLanguageOption.spanish => 'es-ES',
      AppAiLanguageOption.tamil => 'ta-IN',
      AppAiLanguageOption.auto => switch (effectiveLocale.languageCode) {
          'hi' => 'hi-IN',
          'es' => 'es-ES',
          'ta' => 'ta-IN',
          _ => 'en-US',
        },
    };
  }

  ThemeMode get themeMode {
    switch (_themeOption) {
      case AppThemeOption.system:
        return ThemeMode.system;
      case AppThemeOption.light:
        return ThemeMode.light;
      case AppThemeOption.dark:
        return ThemeMode.dark;
    }
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_storageKey);
    final savedAi = prefs.getString(_aiStorageKey);
    final savedTheme = prefs.getString(_themeStorageKey);
    _option = AppLanguageOption.values.firstWhere(
      (item) => item.name == saved,
      orElse: () => AppLanguageOption.english,
    );
    _aiOption = AppAiLanguageOption.values.firstWhere(
      (item) => item.name == savedAi,
      orElse: () => AppAiLanguageOption.english,
    );
    _themeOption = AppThemeOption.values.firstWhere(
      (item) => item.name == savedTheme,
      orElse: () => AppThemeOption.system,
    );
    notifyListeners();
  }

  Future<void> setOption(AppLanguageOption value) async {
    if (_option == value) return;
    _option = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, value.name);
  }

  Future<void> setAiOption(AppAiLanguageOption value) async {
    if (_aiOption == value) return;
    _aiOption = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_aiStorageKey, value.name);
  }

  Future<void> setThemeOption(AppThemeOption value) async {
    if (_themeOption == value) return;
    _themeOption = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeStorageKey, value.name);
  }
}

class AppLocaleScope extends InheritedNotifier<AppLocaleController> {
  const AppLocaleScope({
    super.key,
    required AppLocaleController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppLocaleController of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<AppLocaleScope>();
    assert(scope != null, 'AppLocaleScope not found in widget tree.');
    return scope!.notifier!;
  }
}
