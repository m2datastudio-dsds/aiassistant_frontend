import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'accessibility/accessibility_controller.dart';
import 'localization/app_locale_controller.dart';
import 'localization/app_strings.dart';
import 'net/auth_api.dart';
import 'screens/login_screen.dart';
import 'screens/conversations_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _localeController = AppLocaleController();
  final _accessibilityController = AccessibilityController();
  late final Future<void> _loadAppSettings = Future.wait([
    _localeController.load(),
    _accessibilityController.load(),
  ]);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loadAppSettings,
      builder: (context, snapshot) {
        return AppLocaleScope(
          controller: _localeController,
          child: AccessibilityScope(
            controller: _accessibilityController,
            child: AnimatedBuilder(
              animation: Listenable.merge([
                _localeController,
                _accessibilityController,
              ]),
              builder: (context, _) {
                final strings = AppStrings(_localeController.effectiveLocale);
                final accessibility = _accessibilityController.settings;
                return MaterialApp(
                  title: strings.appTitle,
                  debugShowCheckedModeBanner: false,
                  themeMode: _localeController.themeMode,
                  theme: _buildTheme(
                    Brightness.light,
                    highContrast: accessibility.highContrast,
                  ),
                  darkTheme: _buildTheme(
                    Brightness.dark,
                    highContrast: accessibility.highContrast,
                  ),
                  locale: _localeController.locale,
                  supportedLocales: const [
                    Locale('en'),
                    Locale('hi'),
                    Locale('es'),
                    Locale('ta'),
                  ],
                  localizationsDelegates: const [
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                  ],
                  builder: (context, child) {
                    final media = MediaQuery.of(context);
                    return MediaQuery(
                      data: media.copyWith(
                        textScaler: TextScaler.linear(
                          media.textScaler.scale(accessibility.textScale),
                        ),
                      ),
                      child: child ?? const SizedBox.shrink(),
                    );
                  },
                  home: const SplashGate(),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

ThemeData _buildTheme(
  Brightness brightness, {
  required bool highContrast,
}) {
  final dark = brightness == Brightness.dark;
  final baseScheme = ColorScheme.fromSeed(
    seedColor: highContrast ? const Color(0xFF005FCC) : const Color(0xFF6366F1),
    brightness: brightness,
  );
  final scheme = highContrast
      ? baseScheme.copyWith(
          surface: dark ? Colors.black : Colors.white,
          onSurface: dark ? Colors.white : Colors.black,
          outline: dark ? Colors.white : Colors.black,
          outlineVariant: dark ? Colors.white70 : Colors.black87,
        )
      : baseScheme;

  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor:
        highContrast
            ? (dark ? Colors.black : Colors.white)
            : (dark ? const Color(0xFF070A12) : const Color(0xFFF8FAFC)),
    appBarTheme: AppBarTheme(
      centerTitle: false,
      elevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark
          ? Colors.white.withValues(alpha: highContrast ? 0.14 : 0.08)
          : Colors.white.withValues(alpha: highContrast ? 1 : 0.72),
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide(color: Colors.transparent),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide(
          color: dark
              ? Colors.white.withValues(alpha: highContrast ? 0.72 : 0.12)
              : Colors.black.withValues(alpha: highContrast ? 0.72 : 0.08),
        ),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide(color: Color(0xFF6366F1), width: 1.4),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark
          ? Colors.white.withValues(alpha: highContrast ? 0.14 : 0.08)
          : Colors.white.withValues(alpha: highContrast ? 1 : 0.72),
      margin: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}

class SplashGate extends StatefulWidget {
  const SplashGate({super.key});

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  final _auth = AuthApi();
  late final Future<bool> _sessionFuture = _auth.hasToken();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        return snapshot.data == true
            ? const ConversationsScreen()
            : const LoginScreen();
      },
    );
  }
}

