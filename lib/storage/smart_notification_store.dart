import 'package:shared_preferences/shared_preferences.dart';

import 'token_store.dart';

class SmartNotificationPreferences {
  const SmartNotificationPreferences({
    required this.dailySummaryEnabled,
    required this.dailySummaryHour,
    required this.dailySummaryMinute,
    required this.overdueNudgesEnabled,
  });

  final bool dailySummaryEnabled;
  final int dailySummaryHour;
  final int dailySummaryMinute;
  final bool overdueNudgesEnabled;

  SmartNotificationPreferences copyWith({
    bool? dailySummaryEnabled,
    int? dailySummaryHour,
    int? dailySummaryMinute,
    bool? overdueNudgesEnabled,
  }) {
    return SmartNotificationPreferences(
      dailySummaryEnabled: dailySummaryEnabled ?? this.dailySummaryEnabled,
      dailySummaryHour: dailySummaryHour ?? this.dailySummaryHour,
      dailySummaryMinute: dailySummaryMinute ?? this.dailySummaryMinute,
      overdueNudgesEnabled: overdueNudgesEnabled ?? this.overdueNudgesEnabled,
    );
  }
}

class SmartNotificationStore {
  static const _dailySummaryEnabledKeyPrefix = 'smart_notifications_daily_enabled_v1_';
  static const _dailySummaryHourKeyPrefix = 'smart_notifications_daily_hour_v1_';
  static const _dailySummaryMinuteKeyPrefix = 'smart_notifications_daily_minute_v1_';
  static const _overdueNudgesEnabledKeyPrefix = 'smart_notifications_overdue_enabled_v1_';
  static const _lastSummaryDateKeyPrefix = 'smart_notifications_last_summary_v1_';
  static const _lastNudgeDateKeyPrefix = 'smart_notifications_last_nudge_v1_';

  SmartNotificationStore({TokenStore? tokenStore})
      : _tokenStore = tokenStore ?? TokenStore();

  final TokenStore _tokenStore;

  Future<String> _suffix() async {
    final orgId = await _tokenStore.readOrganizationId();
    if (orgId != null && orgId.isNotEmpty) return orgId;

    final accessToken = await _tokenStore.readAccessToken();
    if (accessToken != null && accessToken.isNotEmpty) {
      return accessToken.hashCode.toString();
    }

    return 'guest';
  }

  Future<String> _dailySummaryEnabledKey() async =>
      '$_dailySummaryEnabledKeyPrefix${await _suffix()}';

  Future<String> _dailySummaryHourKey() async =>
      '$_dailySummaryHourKeyPrefix${await _suffix()}';

  Future<String> _dailySummaryMinuteKey() async =>
      '$_dailySummaryMinuteKeyPrefix${await _suffix()}';

  Future<String> _overdueNudgesEnabledKey() async =>
      '$_overdueNudgesEnabledKeyPrefix${await _suffix()}';

  Future<String> _lastSummaryDateKey() async =>
      '$_lastSummaryDateKeyPrefix${await _suffix()}';

  Future<String> _lastNudgeDateKey() async =>
      '$_lastNudgeDateKeyPrefix${await _suffix()}';

  Future<SmartNotificationPreferences> loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    return SmartNotificationPreferences(
      dailySummaryEnabled: prefs.getBool(await _dailySummaryEnabledKey()) ?? false,
      dailySummaryHour: prefs.getInt(await _dailySummaryHourKey()) ?? 9,
      dailySummaryMinute: prefs.getInt(await _dailySummaryMinuteKey()) ?? 0,
      overdueNudgesEnabled: prefs.getBool(await _overdueNudgesEnabledKey()) ?? true,
    );
  }

  Future<void> savePreferences(SmartNotificationPreferences value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(await _dailySummaryEnabledKey(), value.dailySummaryEnabled);
    await prefs.setInt(await _dailySummaryHourKey(), value.dailySummaryHour);
    await prefs.setInt(await _dailySummaryMinuteKey(), value.dailySummaryMinute);
    await prefs.setBool(await _overdueNudgesEnabledKey(), value.overdueNudgesEnabled);
  }

  Future<String?> readLastSummaryDate() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(await _lastSummaryDateKey());
  }

  Future<void> writeLastSummaryDate(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(await _lastSummaryDateKey(), value);
  }

  Future<String?> readLastNudgeDate() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(await _lastNudgeDateKey());
  }

  Future<void> writeLastNudgeDate(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(await _lastNudgeDateKey(), value);
  }
}
