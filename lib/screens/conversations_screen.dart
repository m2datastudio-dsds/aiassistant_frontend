// ignore_for_file: unused_element, unused_field

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../accessibility/accessibility_controller.dart';
import '../clipboard/clipboard_bottom_sheet.dart';
import '../clipboard/clipboard_provider.dart';
import '../location/location_context.dart';
import '../localization/app_locale_controller.dart';
import '../localization/app_strings.dart';
import '../net/api_client.dart';
import '../net/auth_api.dart';
import '../net/chat_api.dart';
import '../net/clipboard_api.dart';
import '../net/insights_api.dart';
import '../net/vault_api.dart';
import '../storage/onboarding_store.dart';
import '../ui/premium_surface.dart';
import 'chat_screen.dart';
import 'conversational_onboarding_screen.dart';
import 'email_hub_screen.dart';
import 'habit_tracker_screen.dart';
import 'knowledge_vault_screen.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'reminders_screen.dart';
import 'voice_assistant_screen.dart';

class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key});

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen>
    with WidgetsBindingObserver {
  final _chat = ChatApi();
  final _auth = AuthApi();
  final _insightsApi = InsightsApi();
  final _vaultApi = VaultApi();
  final _clipboardProvider = ClipboardProvider();
  final _location = LocationContextService();
  final _onboardingStore = OnboardingStore();
  final _search = TextEditingController();

  bool _loading = true;
  bool _locationAwareEnabled = false;
  bool _onboardingChecked = false;
  bool _pendingEnableLocationAware = false;
  bool _clipboardSheetOpen = false;
  String? _error;
  List<ConversationItem> _items = const [];
  List<FavoriteItem> _favorites = const [];
  AppUsageInsights? _insights;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clipboardProvider.onAnalysis = _showClipboardSuggestion;
    _clipboardProvider.load();
    _loadLocationPreference();
    _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _pendingEnableLocationAware) {
      _completePendingLocationEnable();
    }
  }

  Future<void> _loadLocationPreference() async {
    final enabled = await _location.isEnabled();
    if (!mounted) return;
    setState(() => _locationAwareEnabled = enabled);
  }

  Future<void> _setLocationAwareEnabled(
    bool value,
    void Function(void Function())? setSheetState,
  ) async {
    if (value) {
      final hasAccess = await _location.requestAccess();
      if (!hasAccess) {
        final debug = await _location.debugStatus();
        final permission = await _location.permissionStatus();
        if (permission == LocationPermission.deniedForever) {
          _pendingEnableLocationAware = true;
          await _location.openAppSettings();
        }
        if (!mounted) return;
        await _showLocationStatusDialog(
          title: 'Location access needed',
          debug: debug,
          message: permission == LocationPermission.deniedForever
              ? 'Location permission is blocked for this app.'
              : 'The app could not get location permission.',
          nextSteps: permission == LocationPermission.deniedForever
              ? 'Open app settings and allow Location for this app, then return.'
              : 'Allow location permission for this app, then try again.',
        );
        return;
      }

      final liveLocationReady = await _location.canResolveLiveLocation();
      if (!liveLocationReady) {
        final debug = await _location.debugStatus();
        final serviceEnabled = debug.serviceEnabled;
        if (!serviceEnabled) {
          _pendingEnableLocationAware = true;
          await _location.openLocationSettings();
          if (!mounted) return;
          await _showLocationStatusDialog(
            title: 'Device location is off',
            debug: debug,
            message:
                'Android is reporting that device location/GPS is off for this app.',
            nextSteps:
                'Turn on Location/GPS in phone settings, then return to the app.',
          );
          return;
        }

        if (!mounted) return;
        await _showLocationStatusDialog(
          title: 'Live location fetch failed',
          debug: debug,
          message:
              'Permission is allowed and device location appears to be on, but the app still could not get a live location fix.',
          nextSteps:
              'Open Google Maps once and wait for your current location to appear, then return and enable Location-aware assistant again.',
        );
        return;
      }
    }

    await _location.setEnabled(value);
    if (!mounted) return;
    setState(() => _locationAwareEnabled = value);
    setSheetState?.call(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          value
              ? 'Location-aware assistant enabled'
              : 'Location-aware assistant disabled',
        ),
      ),
    );
  }

  Future<void> _completePendingLocationEnable() async {
    _pendingEnableLocationAware = false;

    final hasAccess = await _location.requestAccess();
    if (!hasAccess) return;

    final liveLocationReady = await _location.canResolveLiveLocation();
    if (!liveLocationReady) return;

    await _location.setEnabled(true);
    if (!mounted) return;
    setState(() => _locationAwareEnabled = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Location-aware assistant enabled'),
      ),
    );
  }

  Future<void> _showLocationStatusDialog({
    required String title,
    required LocationDebugStatus debug,
    required String message,
    required String nextSteps,
  }) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message),
              const SizedBox(height: 8),
              Text(
                'Current status',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text('Permission: ${debug.permission.name}'),
              Text(
                  'Device location service: ${debug.serviceEnabled ? 'on' : 'off'}'),
              Text(
                'Live location test: ${debug.canResolveLiveLocation ? 'passed' : 'failed'}',
              ),
              if ((debug.liveLocationError ?? '').isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'System error: ${debug.liveLocationError}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 14),
              Text(
                'What to do',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(nextSteps),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clipboardProvider.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _chat.listConversations(query: _query);
      final favorites = await _chat.listFavorites();
      AppUsageInsights? insights;
      try {
        insights = await _insightsApi.getInsights();
      } catch (_) {
        insights = null;
      }
      if (!mounted) return;
      setState(() {
        _items = items;
        _favorites = favorites;
        _insights = insights;
      });
      await _maybeOpenOnboarding(itemsCount: items.length);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = AppStrings.of(context).failedLoadConversations);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _maybeOpenOnboarding({required int itemsCount}) async {
    if (_onboardingChecked || itemsCount > 0) return;
    _onboardingChecked = true;
    final completed = await _onboardingStore.isCompleted();
    if (!mounted || completed) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const ConversationalOnboardingScreen(),
      ),
    );
  }

  Future<void> _logout() async {
    await _auth.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _deleteConversation(ConversationItem item) async {
    final strings = AppStrings.of(context);
    final title = item.title ?? strings.untitledConversation;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.deleteConversationQuestion),
        content: Text(
            '${strings.deleteConversationBody} "$title" and all messages in it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.delete),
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
      await _chat.deleteConversation(item.id);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.conversationDeleted)),
      );
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = strings.failedDeleteConversation);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _formatUpdated(DateTime value) {
    final local = value.toLocal();
    final now = DateTime.now();
    final isToday = local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    if (isToday) {
      final hour = local.hour == 0
          ? 12
          : (local.hour > 12 ? local.hour - 12 : local.hour);
      final minute = local.minute.toString().padLeft(2, '0');
      final suffix = local.hour >= 12 ? 'PM' : 'AM';
      return '${AppStrings.of(context).latestUpdate}, $hour:$minute $suffix';
    }
    return '${local.day}/${local.month}/${local.year}';
  }

  void _openChat({String? conversationId}) {
    Navigator.of(context)
        .push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(conversationId: conversationId),
      ),
    )
        .then((_) {
      if (mounted) _load();
    });
  }

  Future<void> _openOnboarding() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const ConversationalOnboardingScreen(),
      ),
    );
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
  }

  void _openKnowledgeVault() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const KnowledgeVaultScreen()),
    );
  }

  Future<void> _openDashboardSettings() async {
    final localeController = AppLocaleScope.of(context);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: const Color(0xFF101827),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return LayoutBuilder(
              builder: (context, _) {
                final sheetMaxHeight = MediaQuery.sizeOf(context).height * 0.72;
                return SafeArea(
                  top: false,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: sheetMaxHeight,
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Settings',
                            style: TextStyle(
                              color: Color(0xFFE6ECFF),
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _SettingsDropdown<AppThemeOption>(
                            icon: Icons.dark_mode_outlined,
                            label: 'Theme',
                            value: localeController.themeOption,
                            items: const [
                              DropdownMenuItem(
                                value: AppThemeOption.system,
                                child: Text('System default'),
                              ),
                              DropdownMenuItem(
                                value: AppThemeOption.light,
                                child: Text('Light'),
                              ),
                              DropdownMenuItem(
                                value: AppThemeOption.dark,
                                child: Text('Dark'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value == null) return;
                              localeController.setThemeOption(value);
                              setSheetState(() {});
                            },
                          ),
                          const SizedBox(height: 10),
                          _SettingsDropdown<AppLanguageOption>(
                            icon: Icons.language_outlined,
                            label: 'Language',
                            value: localeController.option,
                            items: const [
                              DropdownMenuItem(
                                value: AppLanguageOption.system,
                                child: Text('System default'),
                              ),
                              DropdownMenuItem(
                                value: AppLanguageOption.english,
                                child: Text('English'),
                              ),
                              DropdownMenuItem(
                                value: AppLanguageOption.hindi,
                                child: Text('Hindi'),
                              ),
                              DropdownMenuItem(
                                value: AppLanguageOption.spanish,
                                child: Text('Spanish'),
                              ),
                              DropdownMenuItem(
                                value: AppLanguageOption.tamil,
                                child: Text('Tamil'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value == null) return;
                              localeController.setOption(value);
                              setSheetState(() {});
                            },
                          ),
                          const SizedBox(height: 10),
                          _SettingsSwitchTile(
                            icon: Icons.location_on_outlined,
                            title: 'Location-aware assistant',
                            subtitle: 'Use current location for nearby help',
                            value: _locationAwareEnabled,
                            onChanged: (value) {
                              _setLocationAwareEnabled(value, setSheetState);
                            },
                          ),
                          const SizedBox(height: 10),
                          _SettingsSwitchTile(
                            icon: Icons.content_paste_search_outlined,
                            title: 'Contextual Clipboard AI',
                            subtitle:
                                'Detect copied text and suggest smart actions',
                            value: _clipboardProvider.enabled,
                            onChanged: (value) async {
                              await _clipboardProvider.setEnabled(value);
                              setSheetState(() {});
                            },
                          ),
                          const SizedBox(height: 10),
                          _SettingsActionTile(
                            icon: Icons.accessibility_new_outlined,
                            title: 'Accessibility mode',
                            subtitle:
                                'Screen reader labels, large text, contrast',
                            onTap: () {
                              Navigator.of(context).pop();
                              _openAccessibilitySettings();
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _showAllConversations() async {
    final strings = AppStrings.of(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: const Color(0xFF101827),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Conversation history',
                  style: TextStyle(
                    color: Color(0xFFE6ECFF),
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                if (_items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 22),
                    child: Center(
                      child: Text(
                        'No conversations yet',
                        style: TextStyle(
                          color: Color(0xFFA8A2B4),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 420),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const Divider(
                        color: Color(0xFF263552),
                        height: 1,
                      ),
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        final title =
                            item.title ?? strings.untitledConversation;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.chat_bubble_outline,
                            color: Color(0xFF40E4D2),
                          ),
                          title: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFFE6ECFF),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: Text(
                            _formatUpdated(item.updatedAt),
                            style: const TextStyle(color: Color(0xFFA8A2B4)),
                          ),
                          onTap: () {
                            Navigator.of(context).pop();
                            _openChat(conversationId: item.id);
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showFavorites() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: const Color(0xFF101827),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Favorites vault',
                  style: TextStyle(
                    color: Color(0xFFE6ECFF),
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                if (_favorites.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 22),
                    child: Center(
                      child: Text(
                        'No favorites saved yet',
                        style: TextStyle(
                          color: Color(0xFFA8A2B4),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 420),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _favorites.length,
                      separatorBuilder: (_, __) => const Divider(
                        color: Color(0xFF263552),
                        height: 1,
                      ),
                      itemBuilder: (context, index) {
                        final item = _favorites[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.star_outline,
                            color: Color(0xFFE7B4FF),
                          ),
                          title: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFFE6ECFF),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: Text(
                            item.content,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Color(0xFFA8A2B4)),
                          ),
                          onTap: () {
                            Navigator.of(context).pop();
                            _openChat(conversationId: item.conversationId);
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openAccessibilitySettings() async {
    final controller = AccessibilityScope.of(context);
    var draft = controller.settings;

    final saved = await showDialog<AccessibilitySettings>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: const Color(0xFF101827),
            title: const Text(
              'Accessibility mode',
              style: TextStyle(
                color: Color(0xFFE6ECFF),
                fontWeight: FontWeight.w900,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    value: draft.screenReaderLabels,
                    onChanged: (value) {
                      setDialogState(() {
                        draft = draft.copyWith(screenReaderLabels: value);
                      });
                    },
                    secondary: const Icon(Icons.record_voice_over_outlined),
                    title: const Text(
                      'Screen reader support',
                      style: TextStyle(color: Color(0xFFE6ECFF)),
                    ),
                    subtitle: const Text(
                      'Adds clearer labels to buttons, cards, and actions.',
                      style: TextStyle(color: Color(0xFFA8A2B4)),
                    ),
                  ),
                  SwitchListTile(
                    value: draft.largeText,
                    onChanged: (value) {
                      setDialogState(() {
                        draft = draft.copyWith(largeText: value);
                      });
                    },
                    secondary: const Icon(Icons.format_size_outlined),
                    title: const Text(
                      'Large text',
                      style: TextStyle(color: Color(0xFFE6ECFF)),
                    ),
                    subtitle: const Text(
                      'Increases app text size for easier reading.',
                      style: TextStyle(color: Color(0xFFA8A2B4)),
                    ),
                  ),
                  SwitchListTile(
                    value: draft.highContrast,
                    onChanged: (value) {
                      setDialogState(() {
                        draft = draft.copyWith(highContrast: value);
                      });
                    },
                    secondary: const Icon(Icons.contrast_outlined),
                    title: const Text(
                      'High contrast',
                      style: TextStyle(color: Color(0xFFE6ECFF)),
                    ),
                    subtitle: const Text(
                      'Uses stronger borders and simpler colors.',
                      style: TextStyle(color: Color(0xFFA8A2B4)),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(AppStrings.of(context).cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(draft),
                child: Text(AppStrings.of(context).save),
              ),
            ],
          );
        },
      ),
    );

    if (saved == null) return;
    await controller.update(saved);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Accessibility settings saved')),
    );
  }

  Future<String?> _promptQuickActionInput({
    required String title,
    required String hintText,
    required String actionLabel,
  }) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 2,
          maxLines: 5,
          decoration: InputDecoration(hintText: hintText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppStrings.of(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }

  Future<String?> _promptNearbyPlaceType() async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Find nearby places'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'What would you like to find near your current location?',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final suggestion in const [
                    'hospital',
                    'cafe',
                    'restaurant',
                    'ATM',
                    'pharmacy',
                    'hotel',
                  ])
                    ActionChip(
                      label: Text(suggestion),
                      onPressed: () => Navigator.of(context).pop(suggestion),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                autofocus: true,
                minLines: 1,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText:
                      'Or type a place type like bank, clinic, fuel station',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppStrings.of(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Search'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }

  Future<void> _openQuickAction(String action) async {
    switch (action) {
      case 'email':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const EmailHubScreen(
              autoOpenComposer: true,
              initialComposeContext: 'Write a professional email',
            ),
          ),
        );
        break;
      case 'reminder':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const RemindersScreen(
              initialAiPrompt: 'Set a reminder for tomorrow',
            ),
          ),
        );
        break;
      case 'voice':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const VoiceAssistantScreen()),
        );
        break;
      case 'nearby':
        final locationAwareEnabled = await _location.isEnabled();
        if (!locationAwareEnabled) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Turn on Location-aware assistant in Settings first to use nearby place search.',
              ),
            ),
          );
          return;
        }
        final placeType = await _promptNearbyPlaceType();
        if (placeType == null) return;
        Navigator.of(context)
            .push(
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              initialMessage:
                  'Find nearby $placeType near me using my current location. Show real nearby places with name, address when available, and distance from me. Do not guess area names if live place results are weak.',
            ),
          ),
        )
            .then((_) {
          if (mounted) _load();
        });
        break;
      case 'translate':
        final translateText = await _promptQuickActionInput(
          title: 'What text should I translate?',
          hintText: 'Paste the text you want translated',
          actionLabel: 'Translate',
        );
        if (translateText == null) return;
        Navigator.of(context)
            .push(
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              initialQuickAction: 'translate',
              initialQuickActionText: translateText,
            ),
          ),
        )
            .then((_) {
          if (mounted) _load();
        });
        break;
      case 'explain':
      default:
        final explainText = await _promptQuickActionInput(
          title: 'What topic should I explain?',
          hintText: 'Type the topic you want explained simply',
          actionLabel: 'Explain',
        );
        if (explainText == null) return;
        Navigator.of(context)
            .push(
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              initialQuickAction: 'explain',
              initialQuickActionText: explainText,
            ),
          ),
        )
            .then((_) {
          if (mounted) _load();
        });
        break;
    }
  }

  Future<void> _showClipboardSuggestion(ClipboardAnalysis analysis) async {
    if (!mounted || _clipboardSheetOpen || !_clipboardProvider.enabled) return;

    _clipboardSheetOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _clipboardSheetOpen = false;
        return;
      }

      await showClipboardAiBottomSheet(
        context: context,
        analysis: analysis,
        onAction: (action) => _handleClipboardAction(action, analysis),
        onDisable: () async {
          await _clipboardProvider.setEnabled(false);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Contextual Clipboard AI disabled')),
          );
        },
      );

      _clipboardSheetOpen = false;
    });
  }

  Future<void> _handleClipboardAction(
    ClipboardActionSuggestion action,
    ClipboardAnalysis analysis,
  ) async {
    final copiedText = analysis.text;

    switch (action.action) {
      case 'create_reminder':
      case 'add_calendar':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => RemindersScreen(initialAiPrompt: copiedText),
          ),
        );
        break;
      case 'generate_reply':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EmailHubScreen(
              autoOpenComposer: true,
              initialComposeContext:
                  'Generate a professional reply for this copied content:\n\n$copiedText',
            ),
          ),
        );
        break;
      case 'save_vault':
      case 'save_snippet':
      case 'save_location':
      case 'mark_important':
      case 'save_contact':
        await _saveClipboardToVault(analysis, action.label);
        break;
      case 'open_maps':
      case 'navigate':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              initialMessage:
                  'Use this copied location or address and help me with maps or navigation steps:\n\n$copiedText',
            ),
          ),
        );
        break;
      case 'summarize_website':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              initialMessage:
                  'Summarize this website or URL and give key takeaways:\n\n$copiedText',
            ),
          ),
        );
        break;
      case 'explain_code':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              initialMessage:
                  'Explain this code clearly and identify any issues:\n\n$copiedText',
            ),
          ),
        );
        break;
      case 'optimize_code':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              initialMessage:
                  'Optimize this code and explain the improvements:\n\n$copiedText',
            ),
          ),
        );
        break;
      case 'call_number':
      case 'open_link':
      case 'summarize':
      case 'ask_ai':
      default:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              initialMessage:
                  '${action.label} for this copied content:\n\n$copiedText',
            ),
          ),
        );
        break;
    }
  }

  Future<void> _saveClipboardToVault(
    ClipboardAnalysis analysis,
    String actionLabel,
  ) async {
    try {
      await _vaultApi.createNote(
        title: '${analysis.type.toUpperCase()} clipboard note',
        content: analysis.text,
        tags: [
          'clipboard-ai',
          analysis.type,
          actionLabel.toLowerCase().replaceAll(' ', '-'),
        ],
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved to Personal Knowledge Vault')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save to Vault: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final maxW = width >= 900 ? 1120.0 : double.infinity;

    return Scaffold(
      extendBodyBehindAppBar: true,
      drawer: _DashboardSidebar(
        onNewChat: () {
          Navigator.of(context).pop();
          _openChat();
        },
        onOpenIntegrations: () {
          Navigator.of(context).pop();
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const EmailHubScreen()),
          );
        },
        onOpenReminders: () {
          Navigator.of(context).pop();
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const RemindersScreen()),
          );
        },
        onOpenHabitTracker: () {
          Navigator.of(context).pop();
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const HabitTrackerScreen()),
          );
        },
        onOpenVoiceAssistant: () {
          Navigator.of(context).pop();
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const VoiceAssistantScreen()),
          );
        },
        onOpenOnboarding: () {
          Navigator.of(context).pop();
          _openOnboarding();
        },
        onOpenProfile: () {
          Navigator.of(context).pop();
          _openProfile();
        },
        onOpenAccessibility: () {
          Navigator.of(context).pop();
          _openAccessibilitySettings();
        },
        onLogout: () {
          Navigator.of(context).pop();
          _logout();
        },
      ),
      bottomNavigationBar: _DashboardBottomNav(
        onHome: () {},
        onChats: _showAllConversations,
        onAlerts: _openKnowledgeVault,
        onProfile: _openProfile,
      ),
      body: PremiumBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxW),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? _ErrorState(message: _error!, onRetry: _load)
                        : _MobileDashboardContent(
                            items: _items,
                            favorites: _favorites,
                            insights: _insights,
                            query: _query,
                            searchController: _search,
                            formatUpdated: _formatUpdated,
                            onSearch: (value) {
                              _query = value.trim();
                              _load();
                            },
                            onClearSearch: () {
                              _search.clear();
                              _query = '';
                              _load();
                            },
                            onOpenChat: _openChat,
                            onDeleteConversation: _deleteConversation,
                            onOpenIntegrations: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const EmailHubScreen(),
                                ),
                              );
                            },
                            onOpenReminders: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const RemindersScreen(),
                                ),
                              );
                            },
                            onOpenVoiceAssistant: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const VoiceAssistantScreen(),
                                ),
                              );
                            },
                            onOpenSettings: _openDashboardSettings,
                            onOpenAccessibility: _openAccessibilitySettings,
                            onViewAllConversations: _showAllConversations,
                            onOpenFavorites: _showFavorites,
                            onOpenAiQuickAction: _openQuickAction,
                          ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileDashboardContent extends StatelessWidget {
  const _MobileDashboardContent({
    required this.items,
    required this.favorites,
    required this.insights,
    required this.query,
    required this.searchController,
    required this.formatUpdated,
    required this.onSearch,
    required this.onClearSearch,
    required this.onOpenChat,
    required this.onDeleteConversation,
    required this.onOpenIntegrations,
    required this.onOpenReminders,
    required this.onOpenVoiceAssistant,
    required this.onOpenSettings,
    required this.onOpenAccessibility,
    required this.onViewAllConversations,
    required this.onOpenFavorites,
    required this.onOpenAiQuickAction,
  });

  final List<ConversationItem> items;
  final List<FavoriteItem> favorites;
  final AppUsageInsights? insights;
  final String query;
  final TextEditingController searchController;
  final String Function(DateTime value) formatUpdated;
  final ValueChanged<String> onSearch;
  final VoidCallback onClearSearch;
  final void Function({String? conversationId}) onOpenChat;
  final ValueChanged<ConversationItem> onDeleteConversation;
  final VoidCallback onOpenIntegrations;
  final VoidCallback onOpenReminders;
  final VoidCallback onOpenVoiceAssistant;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenAccessibility;
  final VoidCallback onViewAllConversations;
  final VoidCallback onOpenFavorites;
  final ValueChanged<String> onOpenAiQuickAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);

    return DecoratedBox(
      decoration: const BoxDecoration(color: Color(0xFF071022)),
      child: ListView(
        key: const ValueKey('mobile-dashboard-content'),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 106),
        children: [
          Row(
            children: [
              Builder(
                builder: (context) => IconButton(
                  tooltip: 'Open sidebar',
                  onPressed: () => Scaffold.of(context).openDrawer(),
                  icon: const Icon(
                    Icons.menu,
                    color: Color(0xFFE9EDFF),
                    size: 30,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'AI Studio',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: const Color(0xFFE7B4FF),
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Settings',
                onPressed: onOpenSettings,
                icon: const Icon(
                  Icons.settings_outlined,
                  color: Color(0xFFE9EDFF),
                  size: 30,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFF38445D)),
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  Color(0xFF32364F),
                  Color(0xFF1D2A3B),
                  Color(0xFF233E45),
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: const Color(0xFFE6ECFF),
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                    height: 1.04,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Ready to boost your productivity with AI?',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: const Color(0xFFB5AEC4),
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 22),
                _StudioSearchBar(
                  controller: searchController,
                  query: query,
                  onSearch: onSearch,
                  onClear: onClearSearch,
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'AI Quick Actions',
            style: theme.textTheme.titleLarge?.copyWith(
              color: const Color(0xFFE7B4FF),
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _StudioQuickAction(
                  icon: Icons.mail_outline,
                  label: 'Email',
                  color: const Color(0xFFE7B4FF),
                  onTap: () => onOpenAiQuickAction('email'),
                ),
                _StudioQuickAction(
                  icon: Icons.notifications_none_outlined,
                  label: 'Reminder',
                  color: const Color(0xFF40E4D2),
                  onTap: () => onOpenAiQuickAction('reminder'),
                ),
                _StudioQuickAction(
                  icon: Icons.lightbulb_outline,
                  label: 'Explain',
                  color: const Color(0xFFFF98BF),
                  onTap: () => onOpenAiQuickAction('explain'),
                ),
                _StudioQuickAction(
                  icon: Icons.translate_outlined,
                  label: 'Translate',
                  color: const Color(0xFFC681FF),
                  onTap: () => onOpenAiQuickAction('translate'),
                ),
                _StudioQuickAction(
                  icon: Icons.mic_none_outlined,
                  label: 'Voice',
                  color: const Color(0xFF22DDD1),
                  onTap: () => onOpenAiQuickAction('voice'),
                ),
                _StudioQuickAction(
                  icon: Icons.place_outlined,
                  label: 'Nearby',
                  color: const Color(0xFF74B9FF),
                  onTap: () => onOpenAiQuickAction('nearby'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          if (insights != null) ...[
            _StudioInsightsCard(insights: insights!),
            const SizedBox(height: 26),
          ],
          _StudioFavoritesCard(
            favorites: favorites,
            onOpenFavorites: onOpenFavorites,
            onOpenChat: onOpenChat,
          ),
          const SizedBox(height: 26),
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.recentConversations,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: const Color(0xFFE6ECFF),
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                  ),
                ),
              ),
              TextButton(
                onPressed: onViewAllConversations,
                child: const Text(
                  'View all',
                  style: TextStyle(
                    color: Color(0xFF40E4D2),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            _StudioEmptyRecent(onStart: () => onOpenChat())
          else
            ...items.take(3).map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _MobileConversationRow(
                      title: item.title ?? strings.untitledConversation,
                      updatedAt: latestForItem(item),
                      onTap: () => onOpenChat(conversationId: item.id),
                      onDelete: () => onDeleteConversation(item),
                    ),
                  ),
                ),
          const SizedBox(height: 12),
          Center(child: _StudioNewChatButton(onTap: () => onOpenChat())),
        ],
      ),
    );
  }

  String latestForItem(ConversationItem item) => formatUpdated(item.updatedAt);
}

class _SettingsDropdown<T> extends StatelessWidget {
  const _SettingsDropdown({
    required this.icon,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF151D32),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF33405A)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF40E4D2)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFFA8A2B4),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                DropdownButtonHideUnderline(
                  child: DropdownButton<T>(
                    value: value,
                    isExpanded: true,
                    isDense: true,
                    menuMaxHeight: 320,
                    dropdownColor: const Color(0xFF151D32),
                    iconEnabledColor: const Color(0xFFE6ECFF),
                    style: const TextStyle(
                      color: Color(0xFFE6ECFF),
                      fontWeight: FontWeight.w700,
                    ),
                    items: items,
                    onChanged: onChanged,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsActionTile extends StatelessWidget {
  const _SettingsActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF151D32),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF33405A)),
          ),
          child: Row(
            children: [
              Icon(icon, color: const Color(0xFFE7B4FF)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFE6ECFF),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFA8A2B4),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Color(0xFFA8A2B4)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsSwitchTile extends StatelessWidget {
  const _SettingsSwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF151D32),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF33405A)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF40E4D2)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFE6ECFF),
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFA8A2B4),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: const Color(0xFF40E4D2),
          ),
        ],
      ),
    );
  }
}

class _StudioFavoritesCard extends StatelessWidget {
  const _StudioFavoritesCard({
    required this.favorites,
    required this.onOpenFavorites,
    required this.onOpenChat,
  });

  final List<FavoriteItem> favorites;
  final VoidCallback onOpenFavorites;
  final void Function({String? conversationId}) onOpenChat;

  @override
  Widget build(BuildContext context) {
    final count = favorites.length;
    final preview = favorites.take(2).toList();

    return Material(
      color: const Color(0xFF101827).withValues(alpha: 0.88),
      borderRadius: BorderRadius.circular(20),
      shadowColor: const Color(0xFF09111F),
      elevation: 10,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onOpenFavorites,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF263552), width: 1.2),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF141E31), Color(0xFF101827)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF050912).withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2B1D64),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.star_outline,
                      color: Color(0xFFE7B4FF),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Favorites dashboard',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: const Color(0xFFE6ECFF),
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                  ),
                  TextButton(
                    onPressed: onOpenFavorites,
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFBDEBE5),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'View all',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$count saved',
                    style: const TextStyle(
                      color: Color(0xFF40E4D2),
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (preview.isEmpty)
                const Text(
                  'Saved prompts and responses will appear here.',
                  style: TextStyle(
                    color: Color(0xFFA8A2B4),
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                )
              else
                ...preview.map(
                  (item) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFE6ECFF),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    subtitle: Text(
                      item.content,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFFA8A2B4)),
                    ),
                    onTap: () =>
                        onOpenChat(conversationId: item.conversationId),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudioInsightsCard extends StatelessWidget {
  const _StudioInsightsCard({required this.insights});

  final AppUsageInsights insights;

  @override
  Widget build(BuildContext context) {
    final metrics = insights.metrics;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF33405A), width: 1.2),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF152033),
            Color(0xFF1B233D),
            Color(0xFF162742),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF050912).withValues(alpha: 0.26),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF222A4A),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.insights_outlined,
                  color: Color(0xFF40E4D2),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'App Usage Insights',
                      style: TextStyle(
                        color: Color(0xFFE6ECFF),
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'AI analysis of your workspace behavior',
                      style: TextStyle(
                        color: Color(0xFFA8A2B4),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _InsightsScoreBadge(score: insights.score),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            insights.summary,
            style: const TextStyle(
              color: Color(0xFFD6DDF3),
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _InsightsMetricPill(
                label: 'Focus',
                value: insights.focusArea,
                color: const Color(0xFFE7B4FF),
              ),
              _InsightsMetricPill(
                label: 'Momentum',
                value: insights.momentum,
                color: const Color(0xFFFFC66D),
              ),
              _InsightsMetricPill(
                label: 'Due today',
                value: '${metrics.dueTodayReminders}',
                color: const Color(0xFF40E4D2),
              ),
              _InsightsMetricPill(
                label: 'Vault',
                value: '${metrics.vaultNotesTotal}',
                color: const Color(0xFF74B9FF),
              ),
              _InsightsMetricPill(
                label: 'Gmail',
                value: metrics.gmailConnected ? 'Connected' : 'Not linked',
                color: const Color(0xFFFF98BF),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InsightsActionBanner(text: insights.nextBestAction),
          const SizedBox(height: 16),
          if (insights.moduleUsage.isNotEmpty) ...[
            const Text(
              'Module signals',
              style: TextStyle(
                color: Color(0xFFE6ECFF),
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: insights.moduleUsage
                  .map((item) => _InsightsModuleChip(item: item))
                  .toList(),
            ),
            const SizedBox(height: 16),
          ],
          if (insights.strengths.isNotEmpty) ...[
            _InsightsSection(
              title: 'What is going well',
              accent: const Color(0xFF40E4D2),
              items: insights.strengths,
            ),
            const SizedBox(height: 14),
          ],
          if (insights.watchouts.isNotEmpty) ...[
            _InsightsSection(
              title: 'What to watch',
              accent: const Color(0xFFFF98BF),
              items: insights.watchouts,
            ),
            const SizedBox(height: 14),
          ],
          const Text(
            'Personalized tips',
            style: TextStyle(
              color: Color(0xFFE6ECFF),
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 10),
          ...insights.tips.asMap().entries.map(
                (entry) => Padding(
                  padding: EdgeInsets.only(
                    bottom: entry.key == insights.tips.length - 1 ? 0 : 10,
                  ),
                  child: _InsightsTipRow(
                    index: entry.key + 1,
                    text: entry.value,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _InsightsActionBanner extends StatelessWidget {
  const _InsightsActionBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF221B44),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF4A3C7A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.track_changes_outlined,
            color: Color(0xFFE7B4FF),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Next best action',
                  style: TextStyle(
                    color: Color(0xFFE6ECFF),
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: const TextStyle(
                    color: Color(0xFFD6DDF3),
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightsModuleChip extends StatelessWidget {
  const _InsightsModuleChip({required this.item});

  final AppUsageModuleStat item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF101827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2D3B55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.name,
            style: const TextStyle(
              color: Color(0xFFE6ECFF),
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${item.value}',
            style: const TextStyle(
              color: Color(0xFF74B9FF),
              fontWeight: FontWeight.w900,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            item.status,
            style: const TextStyle(
              color: Color(0xFFA8A2B4),
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightsSection extends StatelessWidget {
  const _InsightsSection({
    required this.title,
    required this.accent,
    required this.items,
  });

  final String title;
  final Color accent;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFFE6ECFF),
            fontWeight: FontWeight.w900,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 10),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item,
                    style: const TextStyle(
                      color: Color(0xFFD6DDF3),
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InsightsScoreBadge extends StatelessWidget {
  const _InsightsScoreBadge({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF2C2352),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF51446D)),
      ),
      child: Column(
        children: [
          const Text(
            'Score',
            style: TextStyle(
              color: Color(0xFFA8A2B4),
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$score',
            style: const TextStyle(
              color: Color(0xFFE7B4FF),
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightsMetricPill extends StatelessWidget {
  const _InsightsMetricPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF101827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2D3B55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFA8A2B4),
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightsTipRow extends StatelessWidget {
  const _InsightsTipRow({
    required this.index,
    required this.text,
  });

  final int index;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          margin: const EdgeInsets.only(top: 1),
          decoration: BoxDecoration(
            color: const Color(0xFF1E2B47),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              '$index',
              style: const TextStyle(
                color: Color(0xFF40E4D2),
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Color(0xFFD6DDF3),
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _StudioSearchBar extends StatelessWidget {
  const _StudioSearchBar({
    required this.controller,
    required this.query,
    required this.onSearch,
    required this.onClear,
  });

  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onSearch;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      decoration: BoxDecoration(
        color: const Color(0xFF121A2E).withValues(alpha: 0.74),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF33405A), width: 1.2),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          const Icon(Icons.search, color: Color(0xFFA8A2B4), size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: onSearch,
              style: const TextStyle(
                color: Color(0xFFE6ECFF),
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
              decoration: const InputDecoration(
                hintText: 'Ask me anything...',
                hintStyle: TextStyle(
                  color: Color(0xFFA8A2B4),
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
                border: InputBorder.none,
              ),
            ),
          ),
          if (query.isNotEmpty)
            IconButton(
              tooltip: 'Clear',
              onPressed: onClear,
              icon: const Icon(Icons.close, color: Color(0xFFA8A2B4)),
            ),
        ],
      ),
    );
  }
}

class _StudioQuickAction extends StatelessWidget {
  const _StudioQuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: SizedBox(
          width: 84,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  color: const Color(0xFF151D32),
                  borderRadius: BorderRadius.circular(18),
                  border:
                      Border.all(color: const Color(0xFF33405A), width: 1.2),
                ),
                child: Center(
                  child: Icon(icon, color: color, size: 26),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFC9C0D3),
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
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

class _StudioEmptyRecent extends StatelessWidget {
  const _StudioEmptyRecent({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      constraints: const BoxConstraints(minHeight: 220),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF101827).withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF263552), width: 1.2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: const Color(0xFF232A40),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF424A62)),
            ),
            child: const Icon(
              Icons.chat_bubble_outline,
              color: Color(0xFFA8A2B4),
              size: 38,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No conversations yet',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              color: const Color(0xFFC9C0D3),
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start a new chat to see it here',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF8E8797),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _StudioNewChatButton extends StatelessWidget {
  const _StudioNewChatButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(48),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF9B6BFF).withValues(alpha: 0.32),
            blurRadius: 28,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(48),
        child: InkWell(
          borderRadius: BorderRadius.circular(48),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(48),
              gradient: const LinearGradient(
                colors: [Color(0xFFAF67FF), Color(0xFF46DDD2)],
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, color: Color(0xFF2B164D), size: 24),
                SizedBox(width: 10),
                Text(
                  'New chat',
                  style: TextStyle(
                    color: Color(0xFF2B164D),
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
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

class _MobileDashboardContentOld extends StatelessWidget {
  const _MobileDashboardContentOld({
    required this.items,
    required this.favorites,
    required this.query,
    required this.searchController,
    required this.formatUpdated,
    required this.onSearch,
    required this.onClearSearch,
    required this.onOpenChat,
    required this.onDeleteConversation,
    required this.onDeleteFavorite,
    required this.onOpenIntegrations,
    required this.onOpenReminders,
    required this.onOpenVoiceAssistant,
    required this.onOpenOnboarding,
    required this.onOpenAccessibility,
    required this.onOpenAiQuickAction,
  });

  final List<ConversationItem> items;
  final List<FavoriteItem> favorites;
  final String query;
  final TextEditingController searchController;
  final String Function(DateTime value) formatUpdated;
  final ValueChanged<String> onSearch;
  final VoidCallback onClearSearch;
  final void Function({String? conversationId}) onOpenChat;
  final ValueChanged<ConversationItem> onDeleteConversation;
  final ValueChanged<FavoriteItem> onDeleteFavorite;
  final VoidCallback onOpenIntegrations;
  final VoidCallback onOpenReminders;
  final VoidCallback onOpenVoiceAssistant;
  final VoidCallback onOpenOnboarding;
  final VoidCallback onOpenAccessibility;
  final ValueChanged<String> onOpenAiQuickAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final now = DateTime.now();
    final dateLabel = _weekdayDate(now);
    final latest = items.isEmpty
        ? strings.latestEmpty
        : formatUpdated(items.first.updatedAt);

    return DecoratedBox(
      decoration: const BoxDecoration(color: Color(0xFF070D1A)),
      child: ListView(
        key: const ValueKey('mobile-dashboard-content-old'),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 112),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Builder(
                builder: (context) => IconButton(
                  tooltip: 'Open sidebar',
                  onPressed: () => Scaffold.of(context).openDrawer(),
                  icon: const Icon(Icons.menu, color: Colors.white),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.dashboard,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      dateLabel,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: const Color(0xFF7D8494),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              CircleAvatar(
                radius: 32,
                backgroundColor: const Color(0xFF5B5CF6),
                child: Text(
                  'AI',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF082C33),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF0E7779)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline,
                    size: 16,
                    color: Color(0xFF19C7BD),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Workspace secure',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: const Color(0xFF19C7BD),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _MobileStatTile(
                  value: '${items.length}',
                  label: 'Chats',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MobileStatTile(
                  value: '${favorites.length}',
                  label: 'Saved',
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: _MobileStatTile(
                  value: '',
                  label: 'Active',
                  activeDot: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _MobileSearchBar(
            controller: searchController,
            query: query,
            hintText: strings.searchConversations,
            onSearch: onSearch,
            onClear: onClearSearch,
          ),
          const SizedBox(height: 24),
          _MobileSectionTitle(title: 'Quick actions'),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.35,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: [
              _MobileActionCard(
                icon: Icons.email_outlined,
                title: 'Email',
                subtitle: 'Draft & send',
                color: const Color(0xFF12306A),
                onTap: () => onOpenAiQuickAction('email'),
              ),
              _MobileActionCard(
                icon: Icons.lightbulb_outline,
                title: 'Explain',
                subtitle: 'Any topic',
                color: const Color(0xFF2B1D64),
                onTap: () => onOpenAiQuickAction('explain'),
              ),
              _MobileActionCard(
                icon: Icons.translate_outlined,
                title: 'Translate',
                subtitle: 'Any language',
                color: const Color(0xFF083C46),
                onTap: () => onOpenAiQuickAction('translate'),
              ),
              _MobileActionCard(
                icon: Icons.mic_none_outlined,
                title: 'Voice',
                subtitle: 'Speak to AI',
                color: const Color(0xFF453721),
                onTap: () => onOpenAiQuickAction('voice'),
              ),
              _MobileActionCard(
                icon: Icons.notifications_active_outlined,
                title: 'Reminder',
                subtitle: 'Smart alerts',
                color: const Color(0xFF123C30),
                onTap: () => onOpenAiQuickAction('reminder'),
              ),
              _MobileActionCard(
                icon: Icons.accessibility_new_outlined,
                title: 'Access',
                subtitle: 'Text & contrast',
                color: const Color(0xFF293244),
                onTap: onOpenAccessibility,
              ),
            ],
          ),
          const SizedBox(height: 26),
          _MobileSectionTitle(title: strings.recentConversations),
          const SizedBox(height: 12),
          if (items.isEmpty)
            _MobileEmptyCard(onStart: () => onOpenChat())
          else
            ...items.take(5).map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _MobileConversationRow(
                      title: item.title ?? strings.untitledConversation,
                      updatedAt: latestForItem(item),
                      onTap: () => onOpenChat(conversationId: item.id),
                      onDelete: () => onDeleteConversation(item),
                    ),
                  ),
                ),
          const SizedBox(height: 12),
          _MobileFeatureFooter(
            latest: latest,
            onOpenModules: onOpenIntegrations,
            onOpenReminders: onOpenReminders,
            onOpenVoice: onOpenVoiceAssistant,
          ),
        ],
      ),
    );
  }

  String latestForItem(ConversationItem item) => formatUpdated(item.updatedAt);

  String _weekdayDate(DateTime value) {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${weekdays[value.weekday - 1]}, ${months[value.month - 1]} ${value.day}';
  }
}

class _MobileStatTile extends StatelessWidget {
  const _MobileStatTile({
    required this.value,
    required this.label,
    this.activeDot = false,
  });

  final String value;
  final String label;
  final bool activeDot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: 86,
      decoration: BoxDecoration(
        color: const Color(0xFF101827),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF263552), width: 1.2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (activeDot)
            const Icon(Icons.circle, size: 16, color: Color(0xFF24C7BC))
          else
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          const SizedBox(height: 8),
          Text(
            label.toUpperCase(),
            style: theme.textTheme.labelLarge?.copyWith(
              color: const Color(0xFF7D8494),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileSearchBar extends StatelessWidget {
  const _MobileSearchBar({
    required this.controller,
    required this.query,
    required this.hintText,
    required this.onSearch,
    required this.onClear,
  });

  final TextEditingController controller;
  final String query;
  final String hintText;
  final ValueChanged<String> onSearch;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      decoration: BoxDecoration(
        color: const Color(0xFF101827),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF263552), width: 1.2),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          const Icon(Icons.search, color: Color(0xFF7D8494)),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: onSearch,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: const TextStyle(
                  color: Color(0xFF6D7484),
                  fontWeight: FontWeight.w700,
                ),
                border: InputBorder.none,
              ),
            ),
          ),
          if (query.isNotEmpty)
            IconButton(
              tooltip: 'Clear',
              onPressed: onClear,
              icon: const Icon(Icons.close, color: Color(0xFF7D8494)),
            )
          else
            IconButton(
              tooltip: 'Search',
              onPressed: () => onSearch(controller.text),
              icon: const Icon(Icons.arrow_forward, color: Color(0xFF4B88FF)),
            ),
        ],
      ),
    );
  }
}

class _MobileSectionTitle extends StatelessWidget {
  const _MobileSectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title.toUpperCase(),
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: const Color(0xFF7D8494),
            fontWeight: FontWeight.w900,
            letterSpacing: 1.6,
          ),
    );
  }
}

class _MobileActionCard extends StatelessWidget {
  const _MobileActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: const Color(0xFF101827),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF263552), width: 1.2),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF141E31), Color(0xFF101827)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF050912).withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: const Color(0xFF4B88FF), size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: const Color(0xFFE8EDF7),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF7D8494),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileConversationRow extends StatelessWidget {
  const _MobileConversationRow({
    required this.title,
    required this.updatedAt,
    required this.onTap,
    required this.onDelete,
  });

  final String title;
  final String updatedAt;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: const Color(0xFF101827),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFF263552), width: 1.2),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF10285D),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.chat_bubble_outline,
                  color: Color(0xFF4B88FF),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: const Color(0xFFE8EDF7),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      updatedAt,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF7D8494),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete conversation',
                onPressed: onDelete,
                icon:
                    const Icon(Icons.delete_outline, color: Color(0xFF7D8494)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileEmptyCard extends StatelessWidget {
  const _MobileEmptyCard({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF101827),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF263552), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(Icons.forum_outlined, color: Color(0xFF4B88FF), size: 34),
          const SizedBox(height: 10),
          Text(
            'No conversations yet',
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: onStart,
            icon: const Icon(Icons.add),
            label: const Text('Start chat'),
          ),
        ],
      ),
    );
  }
}

class _MobileFeatureFooter extends StatelessWidget {
  const _MobileFeatureFooter({
    required this.latest,
    required this.onOpenModules,
    required this.onOpenReminders,
    required this.onOpenVoice,
  });

  final String latest;
  final VoidCallback onOpenModules;
  final VoidCallback onOpenReminders;
  final VoidCallback onOpenVoice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF101827),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF263552), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Workspace footer',
            style: theme.textTheme.titleSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Latest activity: $latest',
            style: theme.textTheme.bodySmall?.copyWith(
              color: const Color(0xFF7D8494),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _FooterPill(label: 'Modules', onTap: onOpenModules),
              _FooterPill(label: 'Alerts', onTap: onOpenReminders),
              _FooterPill(label: 'Voice', onTap: onOpenVoice),
            ],
          ),
        ],
      ),
    );
  }
}

class _FooterPill extends StatelessWidget {
  const _FooterPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFFE8EDF7),
        side: const BorderSide(color: Color(0xFF263552)),
      ),
      child: Text(label),
    );
  }
}

class _DashboardBottomNav extends StatelessWidget {
  const _DashboardBottomNav({
    required this.onHome,
    required this.onChats,
    required this.onAlerts,
    required this.onProfile,
  });

  final VoidCallback onHome;
  final VoidCallback onChats;
  final VoidCallback onAlerts;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      decoration: const BoxDecoration(color: Color(0xFF071022)),
      child: Container(
        height: 88,
        decoration: BoxDecoration(
          color: const Color(0xFF0B1428),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border.all(color: const Color(0xFF2B3854), width: 1.2),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: _BottomNavItem(
                  icon: Icons.home_outlined,
                  label: 'Home',
                  selected: true,
                  onTap: onHome,
                ),
              ),
              Expanded(
                child: _BottomNavItem(
                  icon: Icons.history_outlined,
                  label: 'History',
                  onTap: onChats,
                ),
              ),
              Expanded(
                child: _BottomNavItem(
                  icon: Icons.folder_special_outlined,
                  label: 'Vault',
                  onTap: onAlerts,
                ),
              ),
              Expanded(
                child: _BottomNavItem(
                  icon: Icons.person_outline,
                  label: 'Profile',
                  onTap: onProfile,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = selected ? const Color(0xFFB89AE8) : const Color(0xFFA8A2B4);

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
        decoration: selected
            ? BoxDecoration(
                color: const Color(0xFF2A223E),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFB89AE8).withValues(alpha: 0.18),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.items,
    required this.favorites,
    required this.query,
    required this.searchController,
    required this.formatUpdated,
    required this.onSearch,
    required this.onClearSearch,
    required this.onOpenChat,
    required this.onDeleteConversation,
    required this.onDeleteFavorite,
    required this.onOpenIntegrations,
    required this.onOpenReminders,
    required this.onOpenVoiceAssistant,
    required this.onOpenOnboarding,
    required this.onOpenAiQuickAction,
  });

  final List<ConversationItem> items;
  final List<FavoriteItem> favorites;
  final String query;
  final TextEditingController searchController;
  final String Function(DateTime value) formatUpdated;
  final ValueChanged<String> onSearch;
  final VoidCallback onClearSearch;
  final void Function({String? conversationId}) onOpenChat;
  final ValueChanged<ConversationItem> onDeleteConversation;
  final ValueChanged<FavoriteItem> onDeleteFavorite;
  final VoidCallback onOpenIntegrations;
  final VoidCallback onOpenReminders;
  final VoidCallback onOpenVoiceAssistant;
  final VoidCallback onOpenOnboarding;
  final ValueChanged<String> onOpenAiQuickAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final latest = items.isEmpty
        ? strings.latestEmpty
        : formatUpdated(items.first.updatedAt);

    return ListView(
      key: const ValueKey('dashboard-content'),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 96),
      children: [
        _AnimatedEntry(
          child: GlassPanel(
            padding: const EdgeInsets.all(24),
            radius: 22,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 760;
                final headline = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const GradientIconBox(
                        icon: Icons.dashboard_customize_outlined),
                    const SizedBox(height: 18),
                    Text(
                      strings.controlCenter,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      strings.dashboardSubtitle,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                );

                final stats = Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _DashboardStat(
                      label: strings.conversationsCount,
                      value: '${items.length}',
                      icon: Icons.forum_outlined,
                    ),
                    _DashboardStat(
                      label: strings.latestUpdate,
                      value: latest,
                      icon: Icons.schedule_outlined,
                    ),
                    _DashboardStat(
                      label: strings.status,
                      value: strings.ready,
                      icon: Icons.verified_outlined,
                    ),
                  ],
                );

                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      headline,
                      const SizedBox(height: 22),
                      stats,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: headline),
                    const SizedBox(width: 28),
                    Expanded(child: stats),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        _AnimatedEntry(
          delay: const Duration(milliseconds: 45),
          child: GlassPanel(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: onSearch,
                    decoration: InputDecoration(
                      hintText: strings.searchConversations,
                      prefixIcon: const Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  tooltip: strings.search,
                  onPressed: () => onSearch(searchController.text),
                  icon: const Icon(Icons.search),
                ),
                if (query.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: onClearSearch,
                    icon: const Icon(Icons.close),
                    label: Text(strings.clear),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _AnimatedEntry(
          delay: const Duration(milliseconds: 64),
          child: GlassPanel(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.favoritesDashboard,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  strings.favoritesSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                if (favorites.isEmpty)
                  Text(
                    strings.noFavoritesYet,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  Column(
                    children: favorites
                        .take(6)
                        .map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _FavoriteCard(
                              item: item,
                              onTap: () => onOpenChat(
                                  conversationId: item.conversationId),
                              onDelete: () => onDeleteFavorite(item),
                            ),
                          ),
                        )
                        .toList(),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _AnimatedEntry(
          delay: const Duration(milliseconds: 58),
          child: GlassPanel(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI Quick Actions',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'One-tap shortcuts for frequently used AI commands.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _AiActionChip(
                      icon: Icons.email_outlined,
                      label: 'Email',
                      onTap: () => onOpenAiQuickAction('email'),
                    ),
                    _AiActionChip(
                      icon: Icons.notifications_active_outlined,
                      label: 'Reminder',
                      onTap: () => onOpenAiQuickAction('reminder'),
                    ),
                    _AiActionChip(
                      icon: Icons.lightbulb_outline,
                      label: 'Explain',
                      onTap: () => onOpenAiQuickAction('explain'),
                    ),
                    _AiActionChip(
                      icon: Icons.translate_outlined,
                      label: 'Translate',
                      onTap: () => onOpenAiQuickAction('translate'),
                    ),
                    _AiActionChip(
                      icon: Icons.mic_none_outlined,
                      label: 'Voice',
                      onTap: () => onOpenAiQuickAction('voice'),
                    ),
                    _AiActionChip(
                      icon: Icons.place_outlined,
                      label: 'Nearby',
                      onTap: () => onOpenAiQuickAction('nearby'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _AnimatedEntry(
          delay: const Duration(milliseconds: 70),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 760;
              final conversationAction = _QuickActionCard(
                title: strings.startConversation,
                subtitle: strings.conversationActionSubtitle,
                icon: Icons.add_comment_outlined,
                onTap: () => onOpenChat(),
              );
              final modulesAction = _QuickActionCard(
                title: strings.manageModules,
                subtitle: strings.modulesSubtitle,
                icon: Icons.extension_outlined,
                onTap: onOpenIntegrations,
              );
              final remindersAction = _QuickActionCard(
                title: strings.smartReminders,
                subtitle: strings.remindersSubtitle,
                icon: Icons.notifications_active_outlined,
                onTap: onOpenReminders,
              );
              final onboardingAction = _QuickActionCard(
                title: strings.conversationalOnboarding,
                subtitle: strings.onboardingSubtitle,
                icon: Icons.support_agent_outlined,
                onTap: onOpenOnboarding,
              );
              final voiceAction = _QuickActionCard(
                title: strings.voiceAssistant,
                subtitle: strings.voiceAssistantSubtitle,
                icon: Icons.mic_none_outlined,
                onTap: onOpenVoiceAssistant,
              );

              if (compact) {
                return Column(
                  children: [
                    conversationAction,
                    const SizedBox(height: 12),
                    modulesAction,
                    const SizedBox(height: 12),
                    remindersAction,
                    const SizedBox(height: 12),
                    onboardingAction,
                    const SizedBox(height: 12),
                    voiceAction,
                  ],
                );
              }

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                      width: (constraints.maxWidth - 12) / 2,
                      child: conversationAction),
                  SizedBox(
                      width: (constraints.maxWidth - 12) / 2,
                      child: modulesAction),
                  SizedBox(
                      width: (constraints.maxWidth - 12) / 2,
                      child: remindersAction),
                  SizedBox(
                      width: (constraints.maxWidth - 12) / 2,
                      child: onboardingAction),
                  SizedBox(
                      width: (constraints.maxWidth - 12) / 2,
                      child: voiceAction),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 18),
        _AnimatedEntry(
          delay: const Duration(milliseconds: 110),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 340;
              return Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment:
                    compact ? WrapAlignment.start : WrapAlignment.spaceBetween,
                children: [
                  Text(
                    strings.recentConversations,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => onOpenChat(),
                    icon: const Icon(Icons.add),
                    label: Text(strings.newChat),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          _AnimatedEntry(
            delay: const Duration(milliseconds: 150),
            child: _EmptyState(onStart: () => onOpenChat()),
          )
        else
          ...items.asMap().entries.map((entry) {
            final item = entry.value;
            final delayMs = 130 + (entry.key * 35).clamp(0, 220).toInt();
            return _AnimatedEntry(
              delay: Duration(milliseconds: delayMs),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ConversationCard(
                  item: item,
                  updatedAt: formatUpdated(item.updatedAt),
                  onTap: () => onOpenChat(conversationId: item.id),
                  onDelete: () => onDeleteConversation(item),
                ),
              ),
            );
          }),
        const SizedBox(height: 12),
        const _DashboardFooter(),
      ],
    );
  }
}

class _DashboardSidebar extends StatelessWidget {
  const _DashboardSidebar({
    required this.onNewChat,
    required this.onOpenIntegrations,
    required this.onOpenReminders,
    required this.onOpenHabitTracker,
    required this.onOpenVoiceAssistant,
    required this.onOpenOnboarding,
    required this.onOpenProfile,
    required this.onOpenAccessibility,
    required this.onLogout,
  });

  final VoidCallback onNewChat;
  final VoidCallback onOpenIntegrations;
  final VoidCallback onOpenReminders;
  final VoidCallback onOpenHabitTracker;
  final VoidCallback onOpenVoiceAssistant;
  final VoidCallback onOpenOnboarding;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenAccessibility;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              child: Row(
                children: [
                  const GradientIconBox(
                    icon: Icons.auto_awesome_outlined,
                    size: 46,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.appTitle,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Productivity workspace',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 10),
                children: [
                  _SidebarTile(
                    icon: Icons.dashboard_outlined,
                    title: strings.dashboard,
                    selected: true,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  _SidebarTile(
                    icon: Icons.add_comment_outlined,
                    title: strings.newChat,
                    onTap: onNewChat,
                  ),
                  _SidebarTile(
                    icon: Icons.grid_view_outlined,
                    title: strings.openIntegrations,
                    onTap: onOpenIntegrations,
                  ),
                  _SidebarTile(
                    icon: Icons.notifications_active_outlined,
                    title: strings.smartReminders,
                    onTap: onOpenReminders,
                  ),
                  _SidebarTile(
                    icon: Icons.track_changes_outlined,
                    title: 'Habit Tracker',
                    onTap: onOpenHabitTracker,
                  ),
                  _SidebarTile(
                    icon: Icons.mic_none_outlined,
                    title: strings.voiceAssistant,
                    onTap: onOpenVoiceAssistant,
                  ),
                  _SidebarTile(
                    icon: Icons.support_agent_outlined,
                    title: strings.conversationalOnboarding,
                    onTap: onOpenOnboarding,
                  ),
                  _SidebarTile(
                    icon: Icons.person_outline,
                    title: 'Profile',
                    onTap: onOpenProfile,
                  ),
                  _SidebarTile(
                    icon: Icons.accessibility_new_outlined,
                    title: 'Accessibility mode',
                    onTap: onOpenAccessibility,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.verified_outlined,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            strings.ready,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    leading: const Icon(Icons.logout),
                    title: Text(strings.logout),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    onTap: onLogout,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        selected: selected,
        selectedColor: theme.colorScheme.onPrimaryContainer,
        selectedTileColor: theme.colorScheme.primaryContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: onTap,
      ),
    );
  }
}

class _DashboardFooter extends StatelessWidget {
  const _DashboardFooter();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GlassPanel(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      radius: 18,
      child: Wrap(
        spacing: 14,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.shield_outlined,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Secure AI workspace',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Text(
            'Adaptive learning - Accessibility mode - Smart reminders',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardStat extends StatelessWidget {
  const _DashboardStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      constraints: const BoxConstraints(minWidth: 150),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AiActionChip extends StatelessWidget {
  const _AiActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface.withValues(alpha: 0.42),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PressableGlassPanel(
      onTap: onTap,
      semanticLabel: title,
      child: Row(
        children: [
          GradientIconBox(icon: icon, size: 42),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Icon(Icons.arrow_forward, color: theme.colorScheme.primary),
        ],
      ),
    );
  }
}

class _ConversationCard extends StatelessWidget {
  const _ConversationCard({
    required this.item,
    required this.updatedAt,
    required this.onTap,
    required this.onDelete,
  });

  final ConversationItem item;
  final String updatedAt;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final title = item.title ?? strings.untitledConversation;

    return PressableGlassPanel(
      onTap: onTap,
      semanticLabel: '${strings.openConversationSemantic} $title',
      child: Row(
        children: [
          const GradientIconBox(icon: Icons.chat_bubble_outline, size: 44),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${strings.updatedPrefix} $updatedAt',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            tooltip: strings.deleteConversation,
            onPressed: onDelete,
            icon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
          ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant),
        ],
      ),
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({
    required this.item,
    required this.onTap,
    required this.onDelete,
  });

  final FavoriteItem item;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final isPrompt = item.kind == 'PROMPT';

    return PressableGlassPanel(
      onTap: onTap,
      semanticLabel: item.title,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GradientIconBox(
            icon: isPrompt ? Icons.push_pin_outlined : Icons.star_outline,
            size: 42,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isPrompt ? strings.savedPrompt : strings.savedResponse,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.content,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            tooltip: strings.removeFavorite,
            onPressed: onDelete,
            icon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);

    return GlassPanel(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const GradientIconBox(icon: Icons.forum_outlined, size: 54),
          const SizedBox(height: 16),
          Text(
            strings.noConversationsYet,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            strings.emptyConversationSubtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onStart,
            icon: const Icon(Icons.add),
            label: Text(strings.startConversation),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);

    return Center(
      key: const ValueKey('dashboard-error'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: GlassPanel(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline,
                    size: 42, color: theme.colorScheme.error),
                const SizedBox(height: 12),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: Text(strings.tryAgain),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedEntry extends StatelessWidget {
  const _AnimatedEntry({
    required this.child,
    this.delay = Duration.zero,
  });

  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + delay.inMilliseconds),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        final start = delay.inMilliseconds / (420 + delay.inMilliseconds);
        final rawProgress =
            value <= start ? 0.0 : ((value - start) / (1 - start));
        final progress = rawProgress.clamp(0.0, 1.0).toDouble();
        return Opacity(
          opacity: progress,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - progress)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
