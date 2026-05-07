import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../localization/app_locale_controller.dart';
import '../localization/app_strings.dart';
import '../storage/onboarding_store.dart';

class VoiceAssistantScreen extends StatefulWidget {
  const VoiceAssistantScreen({super.key});

  @override
  State<VoiceAssistantScreen> createState() => _VoiceAssistantScreenState();
}

class _VoiceAssistantScreenState extends State<VoiceAssistantScreen> {
  final _speech = stt.SpeechToText();
  final _tts = FlutterTts();
  final _onboardingStore = OnboardingStore();

  bool _speechReady = false;
  bool _isListening = false;
  bool _isSpeaking = false;
  String _recognizedText = '';
  String _status = '';
  String _lastSpokenText = '';
  String _activeLanguageLabel = '';
  bool _localeSynced = false;
  OnboardingProfile? _onboardingProfile;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadOnboardingProfile();
        _setupVoiceTools();
      }
    });
  }

  Future<void> _loadOnboardingProfile() async {
    final profile = await _onboardingStore.loadProfile();
    if (!mounted) return;
    setState(() => _onboardingProfile = profile);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_localeSynced) return;
    _localeSynced = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _syncSpeechPreferences();
      }
    });
  }

  Future<void> _setupVoiceTools() async {
    await _syncSpeechPreferences();
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    _tts.setStartHandler(() {
      if (mounted) setState(() => _isSpeaking = true);
    });
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });

    final available = await _speech.initialize(
      onStatus: (status) {
        if (!mounted) return;
        setState(() {
          _isListening = status == 'listening';
          if (status == 'done' || status == 'notListening') {
            _status = _recognizedText.isEmpty
                ? AppStrings.of(context).tapMicToSpeak
                : AppStrings.of(context).readyToListenAgain;
          }
        });
      },
      onError: (error) {
        if (!mounted) return;
        setState(() {
          _isListening = false;
          _status = 'Speech error: ${error.errorMsg}';
        });
      },
    );

    if (!mounted) return;
    setState(() {
      _speechReady = available;
      _status = available
          ? AppStrings.of(context).tapMicToSpeak
          : AppStrings.of(context).speechRecognitionUnavailable;
    });
  }

  Future<void> _syncSpeechPreferences() async {
    if (!mounted) return;
    final localeController = AppLocaleScope.of(context);
    final strings = AppStrings.of(context);
    await _tts.setLanguage(localeController.effectiveSpeechLocale);
    setState(() {
      _activeLanguageLabel = switch (localeController.aiOption) {
        AppAiLanguageOption.auto => strings.autoDetect,
        AppAiLanguageOption.english => strings.english,
        AppAiLanguageOption.hindi => strings.hindi,
        AppAiLanguageOption.spanish => strings.spanish,
        AppAiLanguageOption.tamil => strings.tamil,
      };
    });
  }

  String _detectLanguageCode(String text) {
    if (RegExp(r'[\u0B80-\u0BFF]').hasMatch(text)) return 'ta-IN';
    if (RegExp(r'[\u0900-\u097F]').hasMatch(text)) return 'hi-IN';
    if (RegExp(r'[\u00C0-\u024F\u00F1\u00D1\u00BF\u00A1]').hasMatch(text)) return 'es-ES';
    return 'en-US';
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _stopListening();
      return;
    }
    await _startListening();
  }

  Future<void> _startListening() async {
    if (!_speechReady) {
      await _setupVoiceTools();
      if (!_speechReady) return;
    }

    await _tts.stop();
    setState(() {
      _recognizedText = '';
      _lastSpokenText = '';
      _status = AppStrings.of(context).listening;
    });

    await _speech.listen(
      listenFor: const Duration(seconds: 20),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
      listenMode: stt.ListenMode.confirmation,
      localeId: AppLocaleScope.of(context).effectiveSpeechLocale,
      onResult: (result) {
        final words = result.recognizedWords.trim();
        if (!mounted) return;
        setState(() {
          _recognizedText = words;
          _status = result.finalResult
              ? AppStrings.of(context).speechRecognized
              : AppStrings.of(context).listening;
        });
        if (result.finalResult) {
          _speakBack(words);
        }
      },
    );
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    if (!mounted) return;
    setState(() {
      _isListening = false;
      _status = _recognizedText.isEmpty
          ? AppStrings.of(context).listeningStopped
          : AppStrings.of(context).speechRecognized;
    });
    await _speakBack(_recognizedText);
  }

  Future<void> _speakBack(String text) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty || cleanText == _lastSpokenText) return;

    _lastSpokenText = cleanText;
    await _tts.stop();
    final localeController = AppLocaleScope.of(context);
    final language = localeController.aiOption == AppAiLanguageOption.auto
        ? _detectLanguageCode(cleanText)
        : localeController.effectiveSpeechLocale;
    await _tts.setLanguage(language);
    if (!mounted) return;
    setState(() => _status = AppStrings.of(context).speakingBack);
    await _tts.speak(cleanText);
  }

  Future<void> _clear() async {
    await _speech.stop();
    await _tts.stop();
    if (!mounted) return;
    setState(() {
      _recognizedText = '';
      _lastSpokenText = '';
      _isListening = false;
      _isSpeaking = false;
      _status = AppStrings.of(context).tapMicToSpeak;
    });
  }

  @override
  void dispose() {
    _speech.stop();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localeController = AppLocaleScope.of(context);
    final strings = AppStrings.of(context);
    final primary = theme.colorScheme.primary;
    final statusIcon = _isListening
        ? Icons.hearing_outlined
        : _isSpeaking
            ? Icons.volume_up_outlined
            : Icons.mic_none_outlined;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.voiceAssistant),
        actions: [
          PopupMenuButton<AppAiLanguageOption>(
            tooltip: strings.voiceLanguage,
            initialValue: localeController.aiOption,
            onSelected: (value) async {
              await localeController.setAiOption(value);
              if (!mounted) return;
              await _syncSpeechPreferences();
            },
            icon: const Icon(Icons.translate_outlined),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: AppAiLanguageOption.auto,
                child: Text('${strings.voiceLanguage}: ${strings.autoDetect}'),
              ),
              PopupMenuItem(
                value: AppAiLanguageOption.english,
                child: Text('${strings.voiceLanguage}: ${strings.english}'),
              ),
              PopupMenuItem(
                value: AppAiLanguageOption.hindi,
                child: Text('${strings.voiceLanguage}: ${strings.hindi}'),
              ),
              PopupMenuItem(
                value: AppAiLanguageOption.spanish,
                child: Text('${strings.voiceLanguage}: ${strings.spanish}'),
              ),
              PopupMenuItem(
                value: AppAiLanguageOption.tamil,
                child: Text('${strings.voiceLanguage}: ${strings.tamil}'),
              ),
            ],
          ),
          IconButton(
            tooltip: strings.clearText,
            onPressed: _clear,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(statusIcon, color: primary, size: 38),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          strings.simpleVoiceAssistant,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _onboardingProfile == null || _recognizedText.isNotEmpty
                              ? _status
                              : '${_status}\n${_onboardingProfile!.primaryGoal}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Chip(
                          avatar: const Icon(Icons.language, size: 18),
                          label: Text(_activeLanguageLabel),
                        ),
                        if (_onboardingProfile != null) ...[
                          const SizedBox(height: 10),
                          Chip(
                            avatar: const Icon(Icons.tune, size: 18),
                            label: Text(_onboardingProfile!.role),
                          ),
                        ],
                        const SizedBox(height: 26),
                        FilledButton.icon(
                          onPressed: _toggleListening,
                          icon: Icon(_isListening ? Icons.stop : Icons.mic),
                          label: Text(
                            _isListening ? strings.stopListening : strings.startListening,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.recognizedText,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(minHeight: 140),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                          child: Text(
                            _recognizedText.isEmpty
                                ? strings.speechAppearsHere
                                : _recognizedText,
                            style: theme.textTheme.bodyLarge?.copyWith(height: 1.45),
                          ),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: _recognizedText.trim().isEmpty
                              ? null
                              : () => _speakBack(_recognizedText),
                          icon: const Icon(Icons.volume_up_outlined),
                          label: Text(strings.speakAgain),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
