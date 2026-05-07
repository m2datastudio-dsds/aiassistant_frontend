import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../net/reminder_api.dart';
import '../platform/browser_timezone.dart';

class ReminderNotificationService {
  ReminderNotificationService._();

  static final instance = ReminderNotificationService._();
  static const _timezoneChannel =
      MethodChannel('com.example.ai_assistant_mobile/timezone');

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  String _localTimezone = 'UTC';

  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    _localTimezone = await localTimezone();
    tz.setLocalLocation(_safeLocation(_localTimezone));

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _plugin.initialize(initSettings);
    await _requestPermissions();
    _initialized = true;
  }

  Future<String> localTimezone() async {
    if (kIsWeb) {
      final browserZone = browserTimeZone();
      if (browserZone != null && browserZone.isNotEmpty) {
        _safeLocation(browserZone);
        return browserZone;
      }
    }

    try {
      final timezone =
          await _timezoneChannel.invokeMethod<String>('getLocalTimezone');
      final name = (timezone ?? '').trim();
      if (name.isEmpty) return _localTimezone;
      _safeLocation(name);
      return name;
    } catch (_) {
      return _localTimezone;
    }
  }

  Future<void> _requestPermissions() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();

    final ios =
        _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    await ios?.requestPermissions(alert: true, badge: true, sound: true);
  }

  Future<bool> scheduleReminder(SmartReminder reminder) async {
    await init();

    if (reminder.status != 'ACTIVE') {
      await cancelReminder(reminder.id);
      return false;
    }

    final scheduledAt = tz.TZDateTime.from(reminder.dueAt.toLocal(), tz.local);
    if (scheduledAt.isBefore(tz.TZDateTime.now(tz.local)) &&
        reminder.recurrence == 'NONE') {
      return false;
    }

    await _schedule(
      reminder: reminder,
      scheduledAt: scheduledAt,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
    return true;
  }

  Future<void> showTestNotification() async {
    await init();
    await _plugin.show(
      1001,
      'Smart Reminders test',
      'Notifications are working on this device.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'smart_reminders',
          'Smart Reminders',
          channelDescription: 'Reminder alerts from AI Assistant',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  Future<void> showSmartSummary({
    required int dueTodayCount,
    required int upcomingCount,
    required int overdueCount,
  }) async {
    await init();
    final parts = <String>[
      if (dueTodayCount > 0) '$dueTodayCount due today',
      if (upcomingCount > 0) '$upcomingCount coming up next',
      if (overdueCount > 0) '$overdueCount overdue',
    ];
    final body = parts.isEmpty ? 'No active reminders need attention right now.' : parts.join(' • ');

    await _plugin.show(
      1002,
      'Smart summary',
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'smart_notifications',
          'Smart Notifications',
          channelDescription: 'Context-aware reminders and summaries',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  Future<void> showMissedReminderNudge(SmartReminder reminder) async {
    await init();
    await _plugin.show(
      1003,
      'Still pending: ${reminder.title}',
      (reminder.notes ?? '').isEmpty
          ? 'This reminder was missed earlier. Open it when you are ready.'
          : reminder.notes,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'smart_notifications',
          'Smart Notifications',
          channelDescription: 'Context-aware reminders and summaries',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: reminder.id,
    );
  }

  Future<void> _schedule({
    required SmartReminder reminder,
    required tz.TZDateTime scheduledAt,
    required AndroidScheduleMode androidScheduleMode,
  }) async {
    try {
      await _plugin.zonedSchedule(
        _notificationId(reminder.id),
        reminder.title,
        (reminder.notes ?? '').isEmpty ? 'Reminder due now' : reminder.notes,
        scheduledAt,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'smart_reminders',
            'Smart Reminders',
            channelDescription: 'Reminder alerts from AI Assistant',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: androidScheduleMode,
        matchDateTimeComponents: _dateTimeComponents(reminder.recurrence),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: reminder.id,
      );
    } catch (_) {
      if (androidScheduleMode != AndroidScheduleMode.exactAllowWhileIdle) {
        rethrow;
      }

      await _plugin.zonedSchedule(
        _notificationId(reminder.id),
        reminder.title,
        (reminder.notes ?? '').isEmpty ? 'Reminder due now' : reminder.notes,
        scheduledAt,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'smart_reminders',
            'Smart Reminders',
            channelDescription: 'Reminder alerts from AI Assistant',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: _dateTimeComponents(reminder.recurrence),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: reminder.id,
      );
    }
  }

  Future<void> cancelReminder(String reminderId) async {
    await init();
    await _plugin.cancel(_notificationId(reminderId));
  }

  int _notificationId(String reminderId) {
    return reminderId.hashCode & 0x7fffffff;
  }

  tz.Location _safeLocation(String timezone) {
    try {
      return tz.getLocation(timezone);
    } catch (_) {
      return tz.getLocation('UTC');
    }
  }

  DateTimeComponents? _dateTimeComponents(String recurrence) {
    switch (recurrence) {
      case 'DAILY':
        return DateTimeComponents.time;
      case 'WEEKLY':
        return DateTimeComponents.dayOfWeekAndTime;
      case 'MONTHLY':
        return DateTimeComponents.dayOfMonthAndTime;
      case 'YEARLY':
        return DateTimeComponents.dateAndTime;
      default:
        return null;
    }
  }
}
