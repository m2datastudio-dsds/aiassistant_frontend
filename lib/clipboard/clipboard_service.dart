import 'dart:async';

import 'package:flutter/services.dart';

class ClipboardService {
  ClipboardService({this.interval = const Duration(seconds: 3)});

  final Duration interval;
  Timer? _timer;
  String? _lastText;

  void start({required void Function(String text) onChanged}) {
    stop();
    _timer = Timer.periodic(interval, (_) => _checkClipboard(onChanged));
    _checkClipboard(onChanged);
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _checkClipboard(void Function(String text) onChanged) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.length < 4) return;
    if (text == _lastText) return;
    _lastText = text;
    onChanged(text);
  }
}