import 'api_client.dart';

class HabitStatsData {
  const HabitStatsData({
    required this.currentStreak,
    required this.longestStreak,
    required this.completionRate,
    required this.totalCompleted,
  });

  final int currentStreak;
  final int longestStreak;
  final num completionRate;
  final int totalCompleted;

  factory HabitStatsData.fromJson(Map<String, dynamic>? json) {
    return HabitStatsData(
      currentStreak: int.tryParse('${json?['currentStreak'] ?? 0}') ?? 0,
      longestStreak: int.tryParse('${json?['longestStreak'] ?? 0}') ?? 0,
      completionRate: num.tryParse('${json?['completionRate'] ?? 0}') ?? 0,
      totalCompleted: int.tryParse('${json?['totalCompleted'] ?? 0}') ?? 0,
    );
  }
}

class HabitLogItem {
  const HabitLogItem({
    required this.id,
    required this.habitId,
    required this.date,
    required this.completed,
    this.notes,
    this.createdAt,
  });

  final String id;
  final String habitId;
  final DateTime date;
  final bool completed;
  final String? notes;
  final DateTime? createdAt;

  factory HabitLogItem.fromJson(Map<String, dynamic> json) {
    return HabitLogItem(
      id: json['id'].toString(),
      habitId: json['habitId'].toString(),
      date: DateTime.parse(json['date'].toString()).toLocal(),
      completed: json['completed'] == true,
      notes: json['notes']?.toString(),
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.tryParse(json['createdAt'].toString())?.toLocal(),
    );
  }
}

class HabitItem {
  const HabitItem({
    required this.id,
    required this.name,
    this.description,
    this.category,
    required this.targetFrequency,
    this.reminderTime,
    required this.startDate,
    required this.isActive,
    required this.completedToday,
    required this.stats,
    required this.logs,
    this.nudge,
  });

  final String id;
  final String name;
  final String? description;
  final String? category;
  final String targetFrequency;
  final String? reminderTime;
  final DateTime startDate;
  final bool isActive;
  final bool completedToday;
  final HabitStatsData stats;
  final List<HabitLogItem> logs;
  final String? nudge;

  factory HabitItem.fromJson(Map<String, dynamic> json) {
    final logs = (json['logs'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => HabitLogItem.fromJson(item.cast<String, dynamic>()))
        .toList();
    return HabitItem(
      id: json['id'].toString(),
      name: (json['name'] ?? '').toString(),
      description: json['description']?.toString(),
      category: json['category']?.toString(),
      targetFrequency: (json['targetFrequency'] ?? 'DAILY').toString(),
      reminderTime: json['reminderTime']?.toString(),
      startDate: DateTime.parse(json['startDate'].toString()).toLocal(),
      isActive: json['isActive'] != false,
      completedToday: json['completedToday'] == true,
      stats: HabitStatsData.fromJson(
        json['stats'] is Map
            ? (json['stats'] as Map).cast<String, dynamic>()
            : null,
      ),
      logs: logs,
      nudge: json['nudge']?.toString(),
    );
  }
}

class HabitDashboardData {
  const HabitDashboardData({
    required this.totalHabits,
    required this.completedToday,
    required this.activeStreaks,
    required this.longestStreak,
    required this.completionRate,
    required this.weeklyCompletionPercentage,
    required this.monthlyCompletionPercentage,
  });

  final int totalHabits;
  final int completedToday;
  final int activeStreaks;
  final int longestStreak;
  final int completionRate;
  final int weeklyCompletionPercentage;
  final int monthlyCompletionPercentage;

  factory HabitDashboardData.fromJson(Map<String, dynamic> json) {
    int intValue(String key) => int.tryParse('${json[key] ?? 0}') ?? 0;
    return HabitDashboardData(
      totalHabits: intValue('totalHabits'),
      completedToday: intValue('completedToday'),
      activeStreaks: intValue('activeStreaks'),
      longestStreak: intValue('longestStreak'),
      completionRate: intValue('completionRate'),
      weeklyCompletionPercentage: intValue('weeklyCompletionPercentage'),
      monthlyCompletionPercentage: intValue('monthlyCompletionPercentage'),
    );
  }
}

class HabitNudge {
  const HabitNudge(
      {required this.habitId, required this.habitName, required this.message});

  final String habitId;
  final String habitName;
  final String message;

  factory HabitNudge.fromJson(Map<String, dynamic> json) {
    return HabitNudge(
      habitId: json['habitId'].toString(),
      habitName: (json['habitName'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
    );
  }
}

class HabitCoachResponse {
  const HabitCoachResponse({required this.message, this.nudge});

  final String message;
  final String? nudge;

  factory HabitCoachResponse.fromJson(Map<String, dynamic> json) {
    return HabitCoachResponse(
      message: (json['message'] ?? '').toString(),
      nudge: json['nudge']?.toString(),
    );
  }
}

class HabitApi {
  HabitApi({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<HabitItem>> listHabits({bool includeInactive = false}) async {
    final data = await _client.get('/habits?includeInactive=$includeInactive');
    final list = (data['habits'] as List? ?? const []).cast<dynamic>();
    return list
        .map(
            (item) => HabitItem.fromJson((item as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<HabitItem> getHabit(String id) async {
    final data = await _client.get('/habits/$id');
    return HabitItem.fromJson((data['habit'] as Map).cast<String, dynamic>());
  }

  Future<HabitItem> createHabit({
    required String name,
    String description = '',
    String category = 'General',
    String targetFrequency = 'DAILY',
    String? reminderTime,
    DateTime? startDate,
  }) async {
    final data = await _client.post('/habits', {
      'name': name,
      'description': description,
      'category': category,
      'targetFrequency': targetFrequency,
      'reminderTime': reminderTime ?? '',
      'startDate': (startDate ?? DateTime.now()).toIso8601String(),
    });
    return HabitItem.fromJson((data['habit'] as Map).cast<String, dynamic>());
  }

  Future<HabitItem> updateHabit({
    required String id,
    String? name,
    String? description,
    String? category,
    String? targetFrequency,
    String? reminderTime,
    DateTime? startDate,
    bool? isActive,
  }) async {
    final data = await _client.put('/habits/$id', {
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (category != null) 'category': category,
      if (targetFrequency != null) 'targetFrequency': targetFrequency,
      if (reminderTime != null) 'reminderTime': reminderTime,
      if (startDate != null) 'startDate': startDate.toIso8601String(),
      if (isActive != null) 'isActive': isActive,
    });
    return HabitItem.fromJson((data['habit'] as Map).cast<String, dynamic>());
  }

  Future<HabitItem> completeHabit(String id,
      {String notes = '', DateTime? date}) async {
    final data = await _client.post('/habits/$id/complete', {
      'notes': notes,
      'date': (date ?? DateTime.now()).toIso8601String(),
    });
    return HabitItem.fromJson((data['habit'] as Map).cast<String, dynamic>());
  }

  Future<void> deleteHabit(String id) async {
    await _client.delete('/habits/$id');
  }

  Future<HabitDashboardData> dashboard() async {
    final data = await _client.get('/habits/dashboard');
    return HabitDashboardData.fromJson(data);
  }

  Future<HabitCoachResponse> coach(String habitId) async {
    final data = await _client.post('/habits/coach', {'habitId': habitId});
    return HabitCoachResponse.fromJson(data);
  }

  Future<List<HabitNudge>> nudges() async {
    final data = await _client.get('/habits/nudges');
    final list = (data['nudges'] as List? ?? const []).cast<dynamic>();
    return list
        .map((item) =>
            HabitNudge.fromJson((item as Map).cast<String, dynamic>()))
        .toList();
  }
}
