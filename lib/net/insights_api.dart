import 'api_client.dart';

class AppUsageMetrics {
  AppUsageMetrics({
    required this.conversationsTotal,
    required this.conversationsLast7Days,
    required this.messagesLast7Days,
    required this.favoritesTotal,
    required this.vaultNotesTotal,
    required this.vaultNotesLast7Days,
    required this.activeReminders,
    required this.overdueReminders,
    required this.dueTodayReminders,
    required this.completedRemindersLast7Days,
    required this.gmailConnected,
    this.gmailAccountEmail,
  });

  final int conversationsTotal;
  final int conversationsLast7Days;
  final int messagesLast7Days;
  final int favoritesTotal;
  final int vaultNotesTotal;
  final int vaultNotesLast7Days;
  final int activeReminders;
  final int overdueReminders;
  final int dueTodayReminders;
  final int completedRemindersLast7Days;
  final bool gmailConnected;
  final String? gmailAccountEmail;

  factory AppUsageMetrics.fromJson(Map<String, dynamic> json) {
    int readInt(String key) => (json[key] as num?)?.toInt() ?? 0;

    return AppUsageMetrics(
      conversationsTotal: readInt('conversationsTotal'),
      conversationsLast7Days: readInt('conversationsLast7Days'),
      messagesLast7Days: readInt('messagesLast7Days'),
      favoritesTotal: readInt('favoritesTotal'),
      vaultNotesTotal: readInt('vaultNotesTotal'),
      vaultNotesLast7Days: readInt('vaultNotesLast7Days'),
      activeReminders: readInt('activeReminders'),
      overdueReminders: readInt('overdueReminders'),
      dueTodayReminders: readInt('dueTodayReminders'),
      completedRemindersLast7Days: readInt('completedRemindersLast7Days'),
      gmailConnected: json['gmailConnected'] == true,
      gmailAccountEmail: json['gmailAccountEmail']?.toString(),
    );
  }
}

class AppUsageInsights {
  AppUsageInsights({
    required this.score,
    required this.focusArea,
    required this.momentum,
    required this.summary,
    required this.tips,
    required this.nextBestAction,
    required this.strengths,
    required this.watchouts,
    required this.moduleUsage,
    required this.metrics,
  });

  final int score;
  final String focusArea;
  final String momentum;
  final String summary;
  final List<String> tips;
  final String nextBestAction;
  final List<String> strengths;
  final List<String> watchouts;
  final List<AppUsageModuleStat> moduleUsage;
  final AppUsageMetrics metrics;

  factory AppUsageInsights.fromJson(Map<String, dynamic> json) {
    final metricsJson = (json['metrics'] as Map?)?.cast<String, dynamic>() ?? const {};

    return AppUsageInsights(
      score: (json['score'] as num?)?.toInt() ?? 0,
      focusArea: json['focusArea']?.toString() ?? 'Consistency',
      momentum: json['momentum']?.toString() ?? 'Building',
      summary: json['summary']?.toString() ?? '',
      tips: (json['tips'] as List? ?? const [])
          .map((item) => item.toString())
          .where((item) => item.trim().isNotEmpty)
          .toList(),
      nextBestAction: json['nextBestAction']?.toString() ?? '',
      strengths: (json['strengths'] as List? ?? const [])
          .map((item) => item.toString())
          .where((item) => item.trim().isNotEmpty)
          .toList(),
      watchouts: (json['watchouts'] as List? ?? const [])
          .map((item) => item.toString())
          .where((item) => item.trim().isNotEmpty)
          .toList(),
      moduleUsage: (json['moduleUsage'] as List? ?? const [])
          .map(
            (item) => AppUsageModuleStat.fromJson(
              (item as Map).cast<String, dynamic>(),
            ),
          )
          .toList(),
      metrics: AppUsageMetrics.fromJson(metricsJson),
    );
  }
}

class AppUsageModuleStat {
  AppUsageModuleStat({
    required this.name,
    required this.value,
    required this.status,
  });

  final String name;
  final int value;
  final String status;

  factory AppUsageModuleStat.fromJson(Map<String, dynamic> json) {
    return AppUsageModuleStat(
      name: json['name']?.toString() ?? '',
      value: (json['value'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? '',
    );
  }
}

class InsightsApi {
  InsightsApi({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<AppUsageInsights> getInsights() async {
    final data = await _client.get('/insights');
    return AppUsageInsights.fromJson(
      (data['insights'] as Map).cast<String, dynamic>(),
    );
  }
}
