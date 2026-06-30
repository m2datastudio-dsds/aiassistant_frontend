import 'package:flutter/material.dart';

import '../accessibility/accessibility_controller.dart';
import '../location/location_context.dart';
import '../localization/app_locale_controller.dart';
import '../localization/app_strings.dart';
import '../net/api_client.dart';
import '../net/chat_api.dart';
import '../storage/onboarding_store.dart';
import '../ui/responsive.dart';
import 'email_hub_screen.dart';
import 'reminders_screen.dart';
import 'voice_assistant_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    this.conversationId,
    this.initialQuickAction,
    this.initialQuickActionText,
    this.initialMessage,
  });
  final String? conversationId;
  final String? initialQuickAction;
  final String? initialQuickActionText;
  final String? initialMessage;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _chat = ChatApi();
  final _location = LocationContextService();
  final _onboardingStore = OnboardingStore();
  final _input = TextEditingController();
  final _scroll = ScrollController();

  bool _loading = false;
  bool _regenerating = false;
  bool _editResending = false;
  bool _incognito = false;
  String? _error;

  String? _conversationId;
  String? _conversationTitle;
  OnboardingProfile? _onboardingProfile;
  List<ChatMessage> _messages = [];
  bool _initialActionHandled = false;
  final Map<String, String> _favoriteIdsByMessageId = {};
  final Set<String> _favoriteBusyIds = <String>{};

  @override
  void initState() {
    super.initState();
    _conversationId = widget.conversationId;
    _loadOnboardingProfile();
    _loadFavorites();
    if (_conversationId != null) {
      _load();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _runInitialQuickActionIfNeeded();
    });
  }

  Future<void> _loadOnboardingProfile() async {
    final profile = await _onboardingStore.loadProfile();
    if (!mounted) return;
    setState(() => _onboardingProfile = profile);
  }

  Future<void> _loadFavorites() async {
    try {
      final favorites = await _chat.listFavorites();
      if (!mounted) return;
      setState(() {
        _favoriteIdsByMessageId
          ..clear()
          ..addEntries(
            favorites.map((item) => MapEntry(item.messageId, item.id)),
          );
      });
    } catch (_) {
      // Favorites are an enhancement; chat should still load without them.
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await _chat.getConversation(_conversationId!);
      if (!mounted) return;
      setState(() {
        _conversationTitle = detail.title;
        _messages = detail.messages;
      });
      _jumpToEnd();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = AppStrings.of(context).failedLoadConversations);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _jumpToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  bool get _busy => _loading || _regenerating || _editResending;

  Future<UserLocationContext?> _locationContext() {
    return _location.currentContextIfEnabled();
  }

  String? get _lastAssistantMessageId {
    for (final message in _messages.reversed) {
      if (message.role == 'ASSISTANT') return message.id;
    }
    return null;
  }

  List<_QuickAiAction> _quickActions(AppStrings strings) {
    final isHindi = strings.locale.languageCode == 'hi';
    return [
      _QuickAiAction(
        icon: Icons.summarize_outlined,
        label: isHindi ? 'सार बताएँ' : 'Summarize',
        prompt:
            'Summarize our conversation so far in a few clear bullet points. If there is not enough context yet, ask me what I want summarized.',
      ),
      _QuickAiAction(
        icon: Icons.auto_fix_high_outlined,
        label: isHindi ? 'सरल करें' : 'Simplify',
        prompt:
            'Rewrite the latest explanation in simpler language. If there is no earlier explanation yet, ask me what I want simplified.',
      ),
      _QuickAiAction(
        icon: Icons.checklist_rtl_outlined,
        label: isHindi ? 'कार्य योजना' : 'Action plan',
        prompt:
            'Create a practical action plan based on our conversation so far. If there is not enough context yet, ask me for the goal first.',
      ),
      _QuickAiAction(
        icon: Icons.trending_up_outlined,
        label: isHindi ? 'अगले कदम' : 'Next steps',
        prompt:
            'Based on our conversation, list the next three best steps. If there is not enough context yet, ask me what I am working on.',
      ),
      _QuickAiAction(
        icon: Icons.lightbulb_outline,
        label: isHindi ? 'विचार मंथन' : 'Brainstorm',
        prompt:
            'Brainstorm five strong ideas or options for this topic. If the topic is still unclear, ask me two short clarifying questions first.',
      ),
    ];
  }

  List<_QuickAiAction> _taskQuickActions(AppStrings strings) {
    final isHindi = strings.locale.languageCode == 'hi';
    return [
      _QuickAiAction(
        icon: Icons.email_outlined,
        label: isHindi ? 'Email' : 'Email',
        prompt: 'email',
      ),
      _QuickAiAction(
        icon: Icons.notifications_active_outlined,
        label: isHindi ? 'Reminder' : 'Reminder',
        prompt: 'reminder',
      ),
      _QuickAiAction(
        icon: Icons.lightbulb_outline,
        label: isHindi ? 'Explain' : 'Explain',
        prompt: 'explain',
      ),
      _QuickAiAction(
        icon: Icons.translate_outlined,
        label: isHindi ? 'Translate' : 'Translate',
        prompt: 'translate',
      ),
      _QuickAiAction(
        icon: Icons.mic_none_outlined,
        label: isHindi ? 'Voice' : 'Voice',
        prompt: 'voice',
      ),
    ];
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    await _sendText(text, clearComposer: true);
  }

  Future<void> _runInitialQuickActionIfNeeded() async {
    if (_initialActionHandled) return;
    final initialMessage = widget.initialMessage?.trim();
    if (initialMessage != null && initialMessage.isNotEmpty) {
      _initialActionHandled = true;
      await _sendText(initialMessage);
      return;
    }

    final action = widget.initialQuickAction?.trim();
    if (action == null || action.isEmpty) return;
    final initialText = widget.initialQuickActionText?.trim() ?? '';
    if ((action == 'explain' || action == 'translate') && initialText.isEmpty) {
      return;
    }
    _initialActionHandled = true;
    await _runQuickActionByName(
      action,
      textOverride: initialText,
    );
  }

  Future<void> _sendText(String text, {bool clearComposer = false}) async {
    if (text.isEmpty || _busy) return;

    setState(() {
      _loading = true;
      _error = null;
      if (clearComposer) {
        _input.clear();
      }
    });

    try {
      final preferredLanguage =
          AppLocaleScope.of(context).preferredAiLanguageCode;
      final locationContext = await _locationContext();
      final (cid, userMsg, assistantMsg) = await _chat.sendMessage(
        conversationId: _conversationId,
        message: text,
        preferredLanguage: preferredLanguage,
        onboardingProfile: _onboardingProfile,
        locationContext: locationContext,
        incognito: _incognito,
        history: _incognito ? _messages : null,
      );

      if (!mounted) return;
      setState(() {
        _conversationId = cid;
        _conversationTitle = _incognito
            ? (AppStrings.of(context).locale.languageCode == 'hi'
                ? 'इन्कॉग्निटो चैट'
                : 'Incognito chat')
            : (_conversationTitle ?? _buildLocalTitle(text));
        _messages = [..._messages, userMsg, assistantMsg];
      });
      _jumpToEnd();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = AppStrings.of(context).failedLoadConversations);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _regenerateResponse({String? assistantMessageId}) async {
    if (_incognito) return;
    final cid = _conversationId;
    final targetId = assistantMessageId ?? _lastAssistantMessageId;
    if (cid == null || targetId == null || _busy) return;

    setState(() {
      _regenerating = true;
      _error = null;
    });

    try {
      final preferredLanguage =
          AppLocaleScope.of(context).preferredAiLanguageCode;
      final locationContext = await _locationContext();
      final reply = await _chat.regenerateResponse(
        conversationId: cid,
        assistantMessageId: targetId,
        preferredLanguage: preferredLanguage,
        onboardingProfile: _onboardingProfile,
        locationContext: locationContext,
      );
      if (!mounted) return;
      setState(() {
        final targetIndex = _messages.indexWhere((m) => m.id == targetId);
        if (targetIndex >= 0) {
          _messages = [
            ..._messages.take(targetIndex),
            reply,
            ..._messages.skip(targetIndex + 1),
          ];
        } else {
          _messages = [..._messages, reply];
        }
      });
      _jumpToEnd();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = AppStrings.of(context).regeneratingResponse);
    } finally {
      if (mounted) setState(() => _regenerating = false);
    }
  }

  Future<void> _toggleFavorite(ChatMessage message) async {
    final cid = _conversationId;
    if (_incognito || cid == null || _favoriteBusyIds.contains(message.id)) return;

    setState(() {
      _favoriteBusyIds.add(message.id);
      _error = null;
    });

    try {
      final existingFavoriteId = _favoriteIdsByMessageId[message.id];
      if (existingFavoriteId != null) {
        await _chat.deleteFavorite(existingFavoriteId);
        if (!mounted) return;
        setState(() => _favoriteIdsByMessageId.remove(message.id));
      } else {
        final favorite = await _chat.createFavorite(
          conversationId: cid,
          messageId: message.id,
        );
        if (!mounted) return;
        setState(() => _favoriteIdsByMessageId[message.id] = favorite.id);
      }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = AppStrings.of(context).failedUpdateFavorite);
    } finally {
      if (mounted) {
        setState(() => _favoriteBusyIds.remove(message.id));
      }
    }
  }

  Future<void> _editAndResend(ChatMessage message) async {
    final cid = _conversationId;
    if ((!_incognito && cid == null) || _busy) return;

    final controller = TextEditingController(text: message.content);
    final edited = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          AppStrings.of(context).locale.languageCode == 'hi'
              ? 'संपादित करें और फिर भेजें'
              : 'Edit and resend',
        ),
        content: TextField(
          controller: controller,
          minLines: 4,
          maxLines: 8,
          autofocus: true,
          decoration: InputDecoration(
            labelText:
                AppStrings.of(context).locale.languageCode == 'hi' ? 'संदेश' : 'Message',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppStrings.of(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(
              AppStrings.of(context).locale.languageCode == 'hi' ? 'फिर भेजें' : 'Resend',
            ),
          ),
        ],
      ),
    );
    controller.dispose();

    if (edited == null || edited.isEmpty || edited == message.content.trim()) return;

    setState(() {
      _editResending = true;
      _error = null;
    });

    try {
      final preferredLanguage =
          AppLocaleScope.of(context).preferredAiLanguageCode;
      final locationContext = await _locationContext();
      late final ChatMessage userMsg;
      late final ChatMessage assistantMsg;

      if (_incognito) {
        final index = _messages.indexWhere((m) => m.id == message.id);
        final history = index <= 0
            ? <ChatMessage>[]
            : _messages.take(index).toList();
        final (_, nextUserMsg, nextAssistantMsg) = await _chat.sendMessage(
          message: edited,
          preferredLanguage: preferredLanguage,
          onboardingProfile: _onboardingProfile,
          locationContext: locationContext,
          incognito: true,
          history: history,
        );
        userMsg = nextUserMsg;
        assistantMsg = nextAssistantMsg;
      } else {
        final (_, nextUserMsg, nextAssistantMsg) = await _chat.editAndResend(
          conversationId: cid!,
          messageId: message.id,
          message: edited,
          preferredLanguage: preferredLanguage,
          onboardingProfile: _onboardingProfile,
          locationContext: locationContext,
        );
        userMsg = nextUserMsg;
        assistantMsg = nextAssistantMsg;
      }
      if (!mounted) return;
      setState(() {
        final index = _messages.indexWhere((m) => m.id == message.id);
        _messages = index >= 0
            ? [
                ..._messages.take(index),
                userMsg,
                assistantMsg,
              ]
            : [..._messages, userMsg, assistantMsg];
      });
      _jumpToEnd();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = AppStrings.of(context).failedDeleteConversation);
    } finally {
      if (mounted) setState(() => _editResending = false);
    }
  }

  String _buildLocalTitle(String message) {
    final cleaned = message.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.isEmpty) return AppStrings.of(context).newChat;
    return cleaned.length > 60 ? '${cleaned.substring(0, 57)}...' : cleaned;
  }

  void _toggleIncognito() {
    if (_conversationId != null || _busy) return;
    _input.clear();
    setState(() {
      _incognito = !_incognito;
      _conversationTitle = _incognito
          ? (AppStrings.of(context).locale.languageCode == 'hi'
              ? 'इन्कॉग्निटो चैट'
              : 'Incognito chat')
          : null;
      _messages = [];
      _error = null;
    });
  }

  Future<void> _editTitle() async {
    final cid = _conversationId;
    if (cid == null || _busy) return;

    final controller = TextEditingController(text: _conversationTitle ?? '');
    final nextTitle = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.of(context).renameConversation),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 120,
          decoration: InputDecoration(
            labelText: AppStrings.of(context).locale.languageCode == 'hi' ? 'शीर्षक' : 'Title',
            hintText: AppStrings.of(context).locale.languageCode == 'hi'
                ? 'उदाहरण: मार्केटिंग ईमेल विचार'
                : 'Example: Marketing email ideas',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppStrings.of(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(AppStrings.of(context).save),
          ),
        ],
      ),
    );
    controller.dispose();

    if (nextTitle == null || nextTitle.isEmpty || nextTitle == _conversationTitle) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final conversation = await _chat.updateConversationTitle(
        conversationId: cid,
        title: nextTitle,
      );
      if (!mounted) return;
      setState(() => _conversationTitle = conversation.title);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = AppStrings.of(context).failedLoadConversations);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _runQuickActionByName(
    String actionName, {
    String textOverride = '',
  }) async {
    if (_busy) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final preferredLanguage =
          AppLocaleScope.of(context).preferredAiLanguageCode;
      final locationContext = await _locationContext();
      final (cid, userMsg, assistantMsg) = await _chat.sendQuickAction(
        conversationId: _conversationId,
        action: actionName,
        text: textOverride.isNotEmpty ? textOverride : _input.text.trim(),
        preferredLanguage: preferredLanguage,
        onboardingProfile: _onboardingProfile,
        locationContext: locationContext,
        incognito: _incognito,
        history: _incognito ? _messages : null,
      );

      if (!mounted) return;
      _input.clear();
      setState(() {
        _conversationId = cid;
        _conversationTitle = _incognito
            ? (AppStrings.of(context).locale.languageCode == 'hi'
                ? 'à¤‡à¤¨à¥à¤•à¥‰à¤—à¥à¤¨à¤¿à¤Ÿà¥‹ à¤šà¥ˆà¤Ÿ'
                : 'Incognito chat')
            : (_conversationTitle ?? _buildLocalTitle(userMsg.content));
        _messages = [..._messages, userMsg, assistantMsg];
      });
      _jumpToEnd();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = AppStrings.of(context).failedLoadConversations);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _runQuickAction(_QuickAiAction action) async {
    final composerText = _input.text.trim();

    switch (action.prompt) {
      case 'email':
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EmailHubScreen(
              autoOpenComposer: true,
              initialComposeContext: composerText,
            ),
          ),
        );
        return;
      case 'reminder':
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const RemindersScreen(),
          ),
        );
        return;
      case 'voice':
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const VoiceAssistantScreen(),
          ),
        );
        return;
      case 'explain':
      case 'translate':
        await _runQuickActionByName(action.prompt);
        return;
      default:
        await _runQuickActionByName(action.prompt);
    }
  }

  Future<void> _deleteCurrentConversation() async {
    final cid = _conversationId;
    if (cid == null || _busy) return;

    final title = _conversationTitle ??
        (AppStrings.of(context).locale.languageCode == 'hi'
            ? 'यह बातचीत'
            : 'this conversation');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.of(context).deleteConversationQuestion),
        content: Text('${AppStrings.of(context).deleteConversationBody} "$title".'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppStrings.of(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(AppStrings.of(context).delete),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _chat.deleteConversation(cid);
      if (!mounted) return;
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = AppStrings.of(context).failedDeleteConversation);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxW = Responsive.maxContentWidth(context);
    final strings = AppStrings.of(context);
    final localeController = AppLocaleScope.of(context);
    final accessibility = AccessibilityScope.of(context).settings;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _conversationTitle ??
              (_incognito
                  ? (strings.locale.languageCode == 'hi' ? 'इन्कॉग्निटो चैट' : 'Incognito chat')
                  : (_conversationId == null ? strings.newChat : strings.chat)),
        ),
        actions: [
          if (_conversationId == null)
            IconButton(
              tooltip: _incognito
                  ? (strings.locale.languageCode == 'hi'
                      ? 'इन्कॉग्निटो बंद करें'
                      : 'Turn off incognito')
                  : (strings.locale.languageCode == 'hi'
                      ? 'इन्कॉग्निटो चालू करें'
                      : 'Turn on incognito'),
              onPressed: _busy ? null : _toggleIncognito,
              icon: Icon(
                _incognito ? Icons.visibility_off_outlined : Icons.history_toggle_off,
              ),
            ),
          PopupMenuButton<AppAiLanguageOption>(
            tooltip: strings.locale.languageCode == 'hi' ? 'AI उत्तर भाषा' : 'AI response language',
            initialValue: localeController.aiOption,
            onSelected: (value) => localeController.setAiOption(value),
            icon: const Icon(Icons.translate_outlined),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: AppAiLanguageOption.auto,
                child: Text('${strings.language}: ${strings.autoDetect}'),
              ),
              PopupMenuItem(
                value: AppAiLanguageOption.english,
                child: Text('${strings.language}: ${strings.english}'),
              ),
              PopupMenuItem(
                value: AppAiLanguageOption.hindi,
                child: Text('${strings.language}: ${strings.hindi}'),
              ),
              PopupMenuItem(
                value: AppAiLanguageOption.spanish,
                child: Text('${strings.language}: ${strings.spanish}'),
              ),
              PopupMenuItem(
                value: AppAiLanguageOption.tamil,
                child: Text('${strings.language}: ${strings.tamil}'),
              ),
            ],
          ),
          if (_conversationId != null)
            IconButton(
              tooltip: strings.renameConversation,
              onPressed: _busy ? null : _editTitle,
              icon: const Icon(Icons.drive_file_rename_outline),
            ),
          if (_conversationId != null)
            IconButton(
              tooltip: strings.deleteConversation,
              onPressed: _busy ? null : _deleteCurrentConversation,
              icon: const Icon(Icons.delete_outline),
            ),
          if (_conversationId != null)
            IconButton(
              tooltip: strings.regenerateLastResponse,
              onPressed: _busy ? null : () => _regenerateResponse(),
              icon: const Icon(Icons.replay_outlined),
            ),
          if (_conversationId != null)
            IconButton(onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxW),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(
                          _incognito ? Icons.visibility_off_outlined : Icons.history,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _incognito
                                ? (strings.locale.languageCode == 'hi'
                                    ? 'इन्कॉग्निटो मोड चालू है: यह चैट निजी रहेगी और हिस्ट्री में सेव नहीं होगी।'
                                    : 'Incognito mode is on: this chat stays private and is not saved to history.')
                                : strings.contextMemoryOn,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Chip(
                          label: Text(
                            switch (localeController.aiOption) {
                              AppAiLanguageOption.auto => strings.autoDetect,
                              AppAiLanguageOption.english => strings.english,
                              AppAiLanguageOption.hindi => strings.hindi,
                              AppAiLanguageOption.spanish => strings.spanish,
                              AppAiLanguageOption.tamil => strings.tamil,
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _error != null && _messages.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(child: Text(_error!, textAlign: TextAlign.center)),
                      )
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.all(16),
                        itemCount:
                            _messages.length + (_loading || _regenerating || _editResending ? 1 : 0),
                        itemBuilder: (context, i) {
                          if ((_loading || _regenerating || _editResending) && i == _messages.length) {
                            final label = _regenerating
                                ? strings.regeneratingResponse
                                : _editResending
                                    ? strings.updatingEditedMessage
                                    : strings.thinking;
                            return Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Chip(
                                  avatar: const SizedBox(
                                    height: 16,
                                    width: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                  label: Text(label),
                                ),
                              ),
                            );
                          }
                          final m = _messages[i];
                          final isUser = m.role == 'USER';
                          final bg = isUser
                              ? Theme.of(context).colorScheme.primaryContainer
                              : Theme.of(context).colorScheme.secondaryContainer;
                          final align = isUser ? Alignment.centerRight : Alignment.centerLeft;
                          final radius = isUser
                              ? const BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(16),
                                  bottomLeft: Radius.circular(16),
                                )
                              : const BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(16),
                                  bottomRight: Radius.circular(16),
                                );
                          final isLastAssistant = m.id == _lastAssistantMessageId;
                          final isFavorite = _favoriteIdsByMessageId.containsKey(m.id);
                          final favoriteBusy = _favoriteBusyIds.contains(m.id);
                          return Align(
                            alignment: align,
                            child: Column(
                              crossAxisAlignment:
                                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  constraints: const BoxConstraints(maxWidth: 560),
                                  decoration: BoxDecoration(
                                    color: bg,
                                    borderRadius: radius,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.04),
                                        blurRadius: 14,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: SelectableText(m.content),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Wrap(
                                    spacing: 6,
                                    children: [
                                      IconButton(
                                        tooltip: isFavorite
                                            ? strings.unpinFromFavorites
                                            : strings.pinToFavorites,
                                        onPressed: _busy || _incognito || favoriteBusy
                                            ? null
                                            : () => _toggleFavorite(m),
                                        icon: Icon(
                                          isFavorite ? Icons.push_pin : Icons.push_pin_outlined,
                                          size: 18,
                                        ),
                                      ),
                                      if (isUser)
                                        TextButton.icon(
                                          onPressed: _busy ? null : () => _editAndResend(m),
                                          icon: const Icon(Icons.edit_outlined, size: 16),
                                          label: Text(strings.editResend),
                                        ),
                                      if (!isUser && isLastAssistant)
                                        TextButton.icon(
                                          onPressed: _busy || _incognito
                                              ? null
                                              : () => _regenerateResponse(assistantMessageId: m.id),
                                          icon: const Icon(Icons.replay_outlined, size: 16),
                                          label: Text(strings.regenerate),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          textField: true,
                          label: accessibility.screenReaderLabels
                              ? 'Message input'
                              : null,
                          child: TextField(
                            controller: _input,
                            minLines: 1,
                            maxLines: 4,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _send(),
                            decoration: InputDecoration(
                              hintText: strings.typeMessage,
                              border: const OutlineInputBorder(
                                borderRadius: BorderRadius.all(Radius.circular(14)),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Semantics(
                        button: true,
                        label: accessibility.screenReaderLabels
                            ? 'Send message'
                            : null,
                        child: IconButton.filled(
                          tooltip: 'Send message',
                          onPressed: _busy ? null : _send,
                          icon: const Icon(Icons.send),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAiAction {
  const _QuickAiAction({
    required this.icon,
    required this.label,
    required this.prompt,
  });

  final IconData icon;
  final String label;
  final String prompt;
}

