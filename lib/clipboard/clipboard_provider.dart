import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../net/clipboard_api.dart';
import 'clipboard_service.dart';

class ClipboardHistoryItem {
  ClipboardHistoryItem({required this.text, required this.type, required this.savedAt});

  final String text;
  final String type;
  final DateTime savedAt;

  Map<String, dynamic> toJson() => {
        'text': text,
        'type': type,
        'savedAt': savedAt.toIso8601String(),
      };

  factory ClipboardHistoryItem.fromJson(Map<String, dynamic> json) {
    return ClipboardHistoryItem(
      text: json['text']?.toString() ?? '',
      type: json['type']?.toString() ?? 'general',
      savedAt: DateTime.tryParse(json['savedAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class ClipboardProvider extends ChangeNotifier {
  ClipboardProvider({ClipboardApi? api, ClipboardService? service})
      : _api = api ?? ClipboardApi(),
        _service = service ?? ClipboardService();

  static const _enabledKey = 'clipboard_ai_enabled';
  static const _historyKey = 'clipboard_ai_history';
  static const _cooldown = Duration(seconds: 18);

  final ClipboardApi _api;
  final ClipboardService _service;

  bool _enabled = true;
  bool _analyzing = false;
  DateTime? _lastPopupAt;
  String? _lastAnalyzedText;
  ClipboardAnalysis? _latest;
  List<ClipboardHistoryItem> _history = const [];
  void Function(ClipboardAnalysis analysis)? onAnalysis;

  bool get enabled => _enabled;
  bool get analyzing => _analyzing;
  ClipboardAnalysis? get latest => _latest;
  List<ClipboardHistoryItem> get history => List.unmodifiable(_history);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_enabledKey) ?? true;
    final rawHistory = prefs.getStringList(_historyKey) ?? const [];
    _history = rawHistory
        .map((item) {
          try {
            return ClipboardHistoryItem.fromJson((jsonDecode(item) as Map).cast<String, dynamic>());
          } catch (_) {
            return null;
          }
        })
        .whereType<ClipboardHistoryItem>()
        .toList();
    if (_enabled) _service.start(onChanged: _handleClipboardText);
    notifyListeners();
  }

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, value);
    if (value) {
      _service.start(onChanged: _handleClipboardText);
    } else {
      _service.stop();
      _latest = null;
    }
    notifyListeners();
  }

  Future<void> refreshNow() async {
    if (!_enabled) return;
    _service.stop();
    _service.start(onChanged: _handleClipboardText);
  }

  Future<void> _handleClipboardText(String text) async {
    if (!_enabled || _analyzing) return;
    if (text == _lastAnalyzedText) return;
    if (_lastPopupAt != null && DateTime.now().difference(_lastPopupAt!) < _cooldown) return;

    _analyzing = true;
    notifyListeners();
    try {
      final analysis = await _api.analyze(text);
      _latest = analysis;
      _lastAnalyzedText = text;
      _lastPopupAt = DateTime.now();
      await _saveHistory(analysis);
      onAnalysis?.call(analysis);
    } catch (_) {
      // Clipboard AI should be proactive, but never disruptive if the API is unavailable.
    } finally {
      _analyzing = false;
      notifyListeners();
    }
  }

  Future<void> _saveHistory(ClipboardAnalysis analysis) async {
    final next = [
      ClipboardHistoryItem(text: analysis.text, type: analysis.type, savedAt: DateTime.now()),
      ..._history.where((item) => item.text != analysis.text),
    ].take(10).toList();
    _history = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_historyKey, next.map((item) => jsonEncode(item.toJson())).toList());
  }

  @override
  void dispose() {
    _service.stop();
    super.dispose();
  }
}