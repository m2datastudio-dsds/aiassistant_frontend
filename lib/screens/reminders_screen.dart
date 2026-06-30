import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../localization/app_strings.dart';
import '../net/api_client.dart';
import '../net/reminder_api.dart';
import '../services/reminder_notification_service.dart';
import '../storage/onboarding_store.dart';
import '../storage/smart_notification_store.dart';
import '../ui/premium_surface.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key, this.initialAiPrompt});

  final String? initialAiPrompt;

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  final _api = ReminderApi();
  final _notifications = ReminderNotificationService.instance;
  final _onboardingStore = OnboardingStore();
  final _smartNotificationStore = SmartNotificationStore();
  final _search = TextEditingController();
  final _aiText = TextEditingController();

  bool _loading = true;
  bool _creatingAi = false;
  String? _error;
  String _status = 'ACTIVE';
  String _query = '';
  String _timezone = 'UTC';
  OnboardingProfile? _onboardingProfile;
  SmartNotificationPreferences _smartNotificationPreferences =
      const SmartNotificationPreferences(
        dailySummaryEnabled: false,
        dailySummaryHour: 9,
        dailySummaryMinute: 0,
        overdueNudgesEnabled: true,
      );
  List<SmartReminder> _items = const [];

  List<SmartReminder> get _activeItems =>
      _items.where((item) => item.status == 'ACTIVE').toList(growable: false);

  List<SmartReminder> get _overdueItems {
    final now = DateTime.now();
    return _activeItems
        .where((item) => item.dueAt.toLocal().isBefore(now))
        .toList(growable: false)
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
  }

  List<SmartReminder> get _dueTodayItems {
    final now = DateTime.now();
    return _activeItems.where((item) {
      final local = item.dueAt.toLocal();
      return local.year == now.year &&
          local.month == now.month &&
          local.day == now.day &&
          local.isAfter(now);
    }).toList(growable: false);
  }

  List<SmartReminder> get _upNextItems {
    final now = DateTime.now();
    final horizon = now.add(const Duration(hours: 24));
    return _activeItems.where((item) {
      final local = item.dueAt.toLocal();
      return local.isAfter(now) && local.isBefore(horizon);
    }).toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _aiText.text = widget.initialAiPrompt ?? '';
    _loadOnboardingProfile();
    _loadSmartNotificationPreferences();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initNotifications();
    });
    _load();
  }

  Future<void> _loadOnboardingProfile() async {
    final profile = await _onboardingStore.loadProfile();
    if (!mounted) return;
    setState(() => _onboardingProfile = profile);
  }

  Future<void> _loadSmartNotificationPreferences() async {
    final preferences = await _smartNotificationStore.loadPreferences();
    if (!mounted) return;
    setState(() => _smartNotificationPreferences = preferences);
  }

  Future<void> _initNotifications() async {
    try {
      await _notifications.init();
      final timezone = await _notifications.localTimezone();
      if (!mounted) return;
      setState(() => _timezone = timezone);
    } catch (_) {
      if (!mounted) return;
      setState(() => _timezone = 'UTC');
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _aiText.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _api.listReminders(status: _status, query: _query);
      if (!mounted) return;
      setState(() => _items = items);
      for (final item in items.where((item) => item.status == 'ACTIVE')) {
        await _scheduleLocalNotification(item, notifyOnError: false);
      }
      await _maybeSendAutomaticSmartNotifications();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '${AppStrings.of(context).failedLoadReminders}: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createWithAi() async {
    final strings = AppStrings.of(context);
    final text = _aiText.text.trim();
    if (text.isEmpty || _creatingAi) return;
    setState(() {
      _creatingAi = true;
      _error = null;
    });
    try {
      final reminder = await _api.createReminderWithAi(
        text: text,
        timezone: _timezone,
        onboardingProfile: _onboardingProfile,
      );
      final scheduled = await _scheduleLocalNotification(reminder);
      _aiText.clear();
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            scheduled
                ? strings.aiReminderCreatedScheduled
                : strings.aiReminderCreatedNotScheduled,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '${strings.failedCreateReminderWithAi}: $e');
    } finally {
      if (mounted) setState(() => _creatingAi = false);
    }
  }

  Future<void> _showManualDialog({SmartReminder? reminder}) async {
    final strings = AppStrings.of(context);
    final title = TextEditingController(text: reminder?.title ?? '');
    final notes = TextEditingController(text: reminder?.notes ?? '');
    var dueAt = reminder?.dueAt.toLocal() ?? DateTime.now().add(const Duration(hours: 1));
    var recurrence = reminder?.recurrence ?? 'NONE';
    var status = reminder?.status ?? 'ACTIVE';
    String? error;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          Future<void> pickDateTime() async {
            final date = await showDatePicker(
              context: context,
              firstDate: DateTime.now().subtract(const Duration(days: 1)),
              lastDate: DateTime.now().add(const Duration(days: 3650)),
              initialDate: dueAt,
            );
            if (date == null || !context.mounted) return;
            final time = await showTimePicker(
              context: context,
              initialTime: TimeOfDay.fromDateTime(dueAt),
            );
            if (time == null) return;
            setModalState(() {
              dueAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
            });
          }

          Future<void> save() async {
            if (title.text.trim().isEmpty) {
              setModalState(() => error = strings.titleRequired);
              return;
            }
            if (status == 'ACTIVE' && !dueAt.isAfter(DateTime.now())) {
              setModalState(() => error = strings.chooseFutureDateTime);
              return;
            }
            try {
              SmartReminder savedReminder;
              if (reminder == null) {
                savedReminder = await _api.createReminder(
                  title: title.text.trim(),
                  notes: notes.text.trim(),
                  dueAt: dueAt,
                  timezone: _timezone,
                  recurrence: recurrence,
                  status: status,
                );
              } else {
                savedReminder = await _api.updateReminder(
                  id: reminder.id,
                  title: title.text.trim(),
                  notes: notes.text.trim(),
                  dueAt: dueAt,
                  timezone: reminder.timezone ?? _timezone,
                  recurrence: recurrence,
                  status: status,
                );
              }
              final scheduled = savedReminder.status == 'ACTIVE'
                  ? await _scheduleLocalNotification(savedReminder)
                  : false;
              if (savedReminder.status != 'ACTIVE') {
                await _cancelLocalNotification(savedReminder.id);
              }
              if (!context.mounted) return;
              Navigator.of(context).pop();
              await _load();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    scheduled
                        ? strings.reminderSavedScheduled
                        : strings.reminderSavedNotScheduled,
                  ),
                ),
              );
            } on ApiException catch (e) {
              setModalState(() => error = e.message);
            } catch (e) {
              setModalState(() => error = '${strings.failedSaveReminder}: $e');
            }
          }

          return AlertDialog(
            title: Text(reminder == null ? strings.createReminder : strings.editReminder),
            content: SizedBox(
              width: 560,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: title,
                      decoration: InputDecoration(labelText: strings.title),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notes,
                      minLines: 2,
                      maxLines: 4,
                      decoration: InputDecoration(labelText: strings.notes),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(strings.dueDateAndTime),
                      subtitle: Text(_formatDateTime(dueAt)),
                      trailing: const Icon(Icons.calendar_month_outlined),
                      onTap: pickDateTime,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: recurrence,
                      decoration: InputDecoration(labelText: strings.repeat),
                      items: [
                        DropdownMenuItem(value: 'NONE', child: Text(strings.doesNotRepeat)),
                        DropdownMenuItem(value: 'DAILY', child: Text(strings.daily)),
                        DropdownMenuItem(value: 'WEEKLY', child: Text(strings.weekly)),
                        DropdownMenuItem(value: 'MONTHLY', child: Text(strings.monthly)),
                        DropdownMenuItem(value: 'YEARLY', child: Text(strings.yearly)),
                      ],
                      onChanged: (value) {
                        if (value != null) setModalState(() => recurrence = value);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      decoration: InputDecoration(labelText: strings.status),
                      items: [
                        DropdownMenuItem(value: 'ACTIVE', child: Text(strings.active)),
                        DropdownMenuItem(value: 'COMPLETED', child: Text(strings.completed)),
                      ],
                      onChanged: (value) {
                        if (value != null) setModalState(() => status = value);
                      },
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        error!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: save,
                child: Text(strings.save),
              ),
            ],
          );
        },
      ),
    );
    title.dispose();
    notes.dispose();
  }

  Future<void> _complete(SmartReminder reminder) async {
    final strings = AppStrings.of(context);
    try {
      final updated = await _api.completeReminder(reminder.id);
      if (updated.status == 'ACTIVE') {
        await _scheduleLocalNotification(updated);
      } else {
        await _cancelLocalNotification(reminder.id);
      }
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '${strings.failedCompleteReminder}: $e');
    }
  }

  Future<void> _delete(SmartReminder reminder) async {
    final strings = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.deleteReminderQuestion),
        content: Text('${strings.deleteReminderBody} "${reminder.title}".'),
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
    try {
      await _api.deleteReminder(reminder.id);
      await _cancelLocalNotification(reminder.id);
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '${strings.failedDeleteReminder}: $e');
    }
  }

  static String _formatDateTime(DateTime value) {
    final local = value.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    final hour12 = ((local.hour + 11) % 12) + 1;
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '$day/$month/${local.year} $hour12:$minute $period';
  }

  static String _formatTimeOfDay(TimeOfDay value) {
    final hour12 = ((value.hour + 11) % 12) + 1;
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute $period';
  }

  Future<void> _showTestNotification() async {
    final strings = AppStrings.of(context);
    try {
      await _notifications.showTestNotification();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.testNotificationSent)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${strings.testNotificationFailed}: $e',
          ),
        ),
      );
    }
  }

  Future<void> _showSmartSummaryNotification() async {
    final strings = AppStrings.of(context);
    try {
      await _notifications.showSmartSummary(
        dueTodayCount: _dueTodayItems.length,
        upcomingCount: _upNextItems.length,
        overdueCount: _overdueItems.length,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.smartSummarySent)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${strings.failedSendSmartNotification}: $e'),
        ),
      );
    }
  }

  Future<void> _showMissedReminderNudge() async {
    final strings = AppStrings.of(context);
    final reminder = _overdueItems.isEmpty ? null : _overdueItems.first;
    if (reminder == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.noMissedReminders)),
      );
      return;
    }

    try {
      await _notifications.showMissedReminderNudge(reminder);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.missedReminderNudgeSent)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${strings.failedSendSmartNotification}: $e'),
        ),
      );
    }
  }

  Future<void> _maybeSendAutomaticSmartNotifications() async {
    await _maybeSendAutomaticSummary();
    await _maybeSendAutomaticOverdueNudge();
  }

  Future<void> _maybeSendAutomaticSummary() async {
    if (!_smartNotificationPreferences.dailySummaryEnabled) return;

    final now = DateTime.now();
    final scheduledAt = DateTime(
      now.year,
      now.month,
      now.day,
      _smartNotificationPreferences.dailySummaryHour,
      _smartNotificationPreferences.dailySummaryMinute,
    );
    if (now.isBefore(scheduledAt)) return;

    final todayKey = '${now.year}-${now.month}-${now.day}';
    final lastSent = await _smartNotificationStore.readLastSummaryDate();
    if (lastSent == todayKey) return;

    try {
      await _notifications.showSmartSummary(
        dueTodayCount: _dueTodayItems.length,
        upcomingCount: _upNextItems.length,
        overdueCount: _overdueItems.length,
      );
      await _smartNotificationStore.writeLastSummaryDate(todayKey);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.of(context).smartNotificationAutoSummarySent),
        ),
      );
    } catch (_) {
      // Leave manual controls available if auto-delivery fails.
    }
  }

  Future<void> _maybeSendAutomaticOverdueNudge() async {
    if (!_smartNotificationPreferences.overdueNudgesEnabled) return;
    if (_overdueItems.isEmpty) return;

    final now = DateTime.now();
    final todayKey = '${now.year}-${now.month}-${now.day}';
    final lastSent = await _smartNotificationStore.readLastNudgeDate();
    if (lastSent == todayKey) return;

    try {
      await _notifications.showMissedReminderNudge(_overdueItems.first);
      await _smartNotificationStore.writeLastNudgeDate(todayKey);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.of(context).smartNotificationAutoNudgeSent),
        ),
      );
    } catch (_) {
      // Leave manual controls available if auto-delivery fails.
    }
  }

  Future<void> _toggleDailySummary(bool value) async {
    final next = _smartNotificationPreferences.copyWith(
      dailySummaryEnabled: value,
    );
    await _smartNotificationStore.savePreferences(next);
    if (!mounted) return;
    setState(() => _smartNotificationPreferences = next);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.of(context).smartNotificationSettingsSaved)),
    );
  }

  Future<void> _toggleOverdueNudges(bool value) async {
    final next = _smartNotificationPreferences.copyWith(
      overdueNudgesEnabled: value,
    );
    await _smartNotificationStore.savePreferences(next);
    if (!mounted) return;
    setState(() => _smartNotificationPreferences = next);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.of(context).smartNotificationSettingsSaved)),
    );
  }

  Future<void> _pickDailySummaryTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _smartNotificationPreferences.dailySummaryHour,
        minute: _smartNotificationPreferences.dailySummaryMinute,
      ),
    );
    if (selected == null) return;

    final next = _smartNotificationPreferences.copyWith(
      dailySummaryHour: selected.hour,
      dailySummaryMinute: selected.minute,
    );
    await _smartNotificationStore.savePreferences(next);
    if (!mounted) return;
    setState(() => _smartNotificationPreferences = next);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.of(context).smartNotificationSettingsSaved)),
    );
  }

  Future<bool> _scheduleLocalNotification(
    SmartReminder reminder, {
    bool notifyOnError = true,
  }) async {
    final strings = AppStrings.of(context);
    try {
      return await _notifications.scheduleReminder(reminder);
    } on PlatformException catch (e) {
      if (!mounted || !notifyOnError) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${strings.reminderCreatedNotificationFailed}: ${e.message ?? e.code}',
          ),
        ),
      );
      return false;
    } catch (_) {
      if (!mounted || !notifyOnError) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.reminderCreatedNotificationFailed)),
      );
      return false;
    }
  }

  Future<void> _cancelLocalNotification(String reminderId) async {
    try {
      await _notifications.cancelReminder(reminderId);
    } catch (_) {
      // The backend state is already correct; notification cleanup can be retried later.
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final maxW = width >= 900 ? 1120.0 : double.infinity;
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(strings.smartReminders, style: theme.textTheme.titleLarge),
        actions: [
          IconButton(
            tooltip: strings.testNotification,
            onPressed: _showTestNotification,
            icon: const Icon(Icons.notification_add_outlined),
          ),
          IconButton(
            tooltip: strings.refresh,
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showManualDialog(),
        icon: const Icon(Icons.add_alert_outlined),
        label: Text(strings.reminder),
      ),
      body: PremiumBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxW),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 96),
                      children: [
                        GlassPanel(
                          radius: 22,
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const GradientIconBox(icon: Icons.notifications_active_outlined),
                              const SizedBox(height: 18),
                              Text(
                                strings.rememberAnythingNaturally,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                strings.reminderHeroSubtitle,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        GlassPanel(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              TextField(
                                controller: _aiText,
                                minLines: 2,
                                maxLines: 4,
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(Icons.auto_awesome),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.centerRight,
                                child: FilledButton.icon(
                                  onPressed: _creatingAi ? null : _createWithAi,
                                  icon: const Icon(Icons.auto_awesome),
                                  label: Text(_creatingAi ? strings.creating : strings.createWithAi),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        GlassPanel(
                          padding: const EdgeInsets.all(14),
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SizedBox(
                                width: width < 700 ? double.infinity : 420,
                                child: TextField(
                                  controller: _search,
                                  textInputAction: TextInputAction.search,
                                  onSubmitted: (value) {
                                    _query = value.trim();
                                    _load();
                                  },
                                  decoration: InputDecoration(
                                    hintText: strings.searchReminders,
                                    prefixIcon: const Icon(Icons.search),
                                  ),
                                ),
                              ),
                              DropdownButton<String>(
                                value: _status,
                                items: [
                                  DropdownMenuItem(value: 'ACTIVE', child: Text(strings.active)),
                                  DropdownMenuItem(value: 'COMPLETED', child: Text(strings.completed)),
                                  DropdownMenuItem(value: 'ALL', child: Text(strings.all)),
                                ],
                                onChanged: (value) {
                                  if (value == null) return;
                                  setState(() => _status = value);
                                  _load();
                                },
                              ),
                              IconButton.filled(
                                onPressed: () {
                                  _query = _search.text.trim();
                                  _load();
                                },
                                icon: const Icon(Icons.search),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        GlassPanel(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.smartNotifications,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                strings.smartNotificationsSubtitle,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  Chip(
                                    avatar: const Icon(Icons.today_outlined, size: 18),
                                    label: Text('${strings.dueToday}: ${_dueTodayItems.length}'),
                                  ),
                                  Chip(
                                    avatar: const Icon(Icons.warning_amber_outlined, size: 18),
                                    label: Text('${strings.overdue}: ${_overdueItems.length}'),
                                  ),
                                  Chip(
                                    avatar: const Icon(Icons.schedule_outlined, size: 18),
                                    label: Text('${strings.upNext}: ${_upNextItems.length}'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                value: _smartNotificationPreferences.dailySummaryEnabled,
                                onChanged: _toggleDailySummary,
                                title: Text(strings.dailySummaryAutomation),
                                subtitle: Text(
                                  '${strings.dailySummaryAt}: ${_formatTimeOfDay(TimeOfDay(hour: _smartNotificationPreferences.dailySummaryHour, minute: _smartNotificationPreferences.dailySummaryMinute))}',
                                ),
                                secondary: const Icon(Icons.schedule_send_outlined),
                              ),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: _smartNotificationPreferences.dailySummaryEnabled
                                      ? _pickDailySummaryTime
                                      : null,
                                  icon: const Icon(Icons.access_time_outlined),
                                  label: Text(strings.dailySummaryAt),
                                ),
                              ),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                value: _smartNotificationPreferences.overdueNudgesEnabled,
                                onChanged: _toggleOverdueNudges,
                                title: Text(strings.overdueNudgeAutomation),
                                subtitle: Text(
                                  _overdueItems.isEmpty
                                      ? strings.noMissedReminders
                                      : '${_overdueItems.length} ${strings.overdue.toLowerCase()}',
                                ),
                                secondary: const Icon(Icons.notification_important_outlined),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  FilledButton.icon(
                                    onPressed: _showSmartSummaryNotification,
                                    icon: const Icon(Icons.insights_outlined),
                                    label: Text(strings.sendSmartSummary),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _showMissedReminderNudge,
                                    icon: const Icon(Icons.notifications_active_outlined),
                                    label: Text(strings.sendMissedReminderNudge),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ],
                        const SizedBox(height: 16),
                        if (_items.isEmpty)
                          GlassPanel(
                            child: Column(
                              children: [
                                const GradientIconBox(icon: Icons.notifications_none, size: 54),
                                const SizedBox(height: 16),
                                Text(
                                  strings.noRemindersYet,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  strings.createReminderSubtitle,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ..._items.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _ReminderCard(
                                reminder: item,
                                onEdit: () => _showManualDialog(reminder: item),
                                onComplete: () => _complete(item),
                                onDelete: () => _delete(item),
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.reminder,
    required this.onEdit,
    required this.onComplete,
    required this.onDelete,
  });

  final SmartReminder reminder;
  final VoidCallback onEdit;
  final VoidCallback onComplete;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final completed = reminder.status == 'COMPLETED';

    return GlassPanel(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GradientIconBox(
            icon: completed ? Icons.check_circle_outline : Icons.alarm_outlined,
            size: 44,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reminder.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    decoration: completed ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${strings.due} ${_RemindersScreenState._formatDateTime(reminder.dueAt)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if ((reminder.notes ?? '').isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(reminder.notes!),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(label: Text(reminder.recurrence == 'NONE' ? strings.oneTime : reminder.recurrence)),
                    Chip(
                      label: Text(reminder.status == 'COMPLETED' ? strings.completed : strings.active),
                    ),
                    Chip(label: Text(strings.localAlert)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              IconButton(
                tooltip: strings.edit,
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: strings.delete,
                onPressed: onDelete,
                icon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
