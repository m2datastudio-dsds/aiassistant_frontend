import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccessibilitySettings {
  const AccessibilitySettings({
    required this.screenReaderLabels,
    required this.largeText,
    required this.highContrast,
  });

  static const defaults = AccessibilitySettings(
    screenReaderLabels: true,
    largeText: false,
    highContrast: false,
  );

  final bool screenReaderLabels;
  final bool largeText;
  final bool highContrast;

  double get textScale => largeText ? 1.22 : 1.0;

  AccessibilitySettings copyWith({
    bool? screenReaderLabels,
    bool? largeText,
    bool? highContrast,
  }) {
    return AccessibilitySettings(
      screenReaderLabels: screenReaderLabels ?? this.screenReaderLabels,
      largeText: largeText ?? this.largeText,
      highContrast: highContrast ?? this.highContrast,
    );
  }
}

class AccessibilityController extends ChangeNotifier {
  static const _screenReaderLabelsKey = 'accessibility_screen_reader_labels_v1';
  static const _largeTextKey = 'accessibility_large_text_v1';
  static const _highContrastKey = 'accessibility_high_contrast_v1';

  AccessibilitySettings _settings = AccessibilitySettings.defaults;

  AccessibilitySettings get settings => _settings;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _settings = AccessibilitySettings(
      screenReaderLabels:
          prefs.getBool(_screenReaderLabelsKey) ??
              AccessibilitySettings.defaults.screenReaderLabels,
      largeText:
          prefs.getBool(_largeTextKey) ??
              AccessibilitySettings.defaults.largeText,
      highContrast:
          prefs.getBool(_highContrastKey) ??
              AccessibilitySettings.defaults.highContrast,
    );
    notifyListeners();
  }

  Future<void> update(AccessibilitySettings value) async {
    _settings = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_screenReaderLabelsKey, value.screenReaderLabels);
    await prefs.setBool(_largeTextKey, value.largeText);
    await prefs.setBool(_highContrastKey, value.highContrast);
  }
}

class AccessibilityScope extends InheritedNotifier<AccessibilityController> {
  const AccessibilityScope({
    super.key,
    required AccessibilityController controller,
    required super.child,
  }) : super(notifier: controller);

  static AccessibilityController of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<AccessibilityScope>();
    assert(scope != null, 'AccessibilityScope not found in widget tree.');
    return scope!.notifier!;
  }
}
