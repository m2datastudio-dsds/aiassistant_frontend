import 'api_client.dart';
import '../storage/onboarding_store.dart';

class SmartReminder {
  SmartReminder({
    required this.id,
    required this.title,
    this.notes,
    required this.dueAt,
    this.timezone,
    required this.status,
    required this.recurrence,
    this.notificationId,
  });

  final String id;
  final String title;
  final String? notes;
  final DateTime dueAt;
  final String? timezone;
  final String status;
  final String recurrence;
  final String? notificationId;

  factory SmartReminder.fromJson(Map<String, dynamic> json) {
    return SmartReminder(
      id: json['id'].toString(),
      title: json['title'].toString(),
      notes: json['notes']?.toString(),
      dueAt: DateTime.parse(json['dueAt'].toString()),
      timezone: json['timezone']?.toString(),
      status: json['status'].toString(),
      recurrence: json['recurrence'].toString(),
      notificationId: json['notificationId']?.toString(),
    );
  }
}

class ReminderApi {
  ReminderApi({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<SmartReminder>> listReminders({
    String status = 'ACTIVE',
    String? query,
    int page = 0,
    int pageSize = 20,
  }) async {
    final params = <String>[
      'status=${Uri.encodeQueryComponent(status)}',
      'page=$page',
      'pageSize=$pageSize',
    ];
    final q = query?.trim() ?? '';
    if (q.isNotEmpty) params.add('q=${Uri.encodeQueryComponent(q)}');
    final data = await _client.get('/reminders?${params.join('&')}');
    final list = (data['reminders'] as List? ?? const []).cast<dynamic>();
    return list
        .map((e) => SmartReminder.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<SmartReminder> createReminder({
    required String title,
    String? notes,
    required DateTime dueAt,
    String? timezone,
    String recurrence = 'NONE',
    String status = 'ACTIVE',
  }) async {
    final data = await _client.post('/reminders', {
      'title': title,
      'notes': notes ?? '',
      'dueAt': dueAt.toIso8601String(),
      'timezone': timezone ?? '',
      'recurrence': recurrence,
      'status': status,
    });
    return SmartReminder.fromJson((data['reminder'] as Map).cast<String, dynamic>());
  }

  Future<SmartReminder> createReminderWithAi({
    required String text,
    String timezone = 'UTC',
    OnboardingProfile? onboardingProfile,
  }) async {
    final data = await _client.post('/reminders/ai', {
      'text': text,
      'timezone': timezone,
      if (onboardingProfile != null) 'onboardingProfile': onboardingProfile.toJson(),
    });
    return SmartReminder.fromJson((data['reminder'] as Map).cast<String, dynamic>());
  }

  Future<SmartReminder> updateReminder({
    required String id,
    String? title,
    String? notes,
    DateTime? dueAt,
    String? timezone,
    String? recurrence,
    String? status,
  }) async {
    final data = await _client.put('/reminders/$id', {
      if (title != null) 'title': title,
      if (notes != null) 'notes': notes,
      if (dueAt != null) 'dueAt': dueAt.toIso8601String(),
      if (timezone != null) 'timezone': timezone,
      if (recurrence != null) 'recurrence': recurrence,
      if (status != null) 'status': status,
    });
    return SmartReminder.fromJson((data['reminder'] as Map).cast<String, dynamic>());
  }

  Future<SmartReminder> completeReminder(String id) async {
    final data = await _client.post('/reminders/$id/complete', {});
    return SmartReminder.fromJson((data['reminder'] as Map).cast<String, dynamic>());
  }

  Future<void> deleteReminder(String id) async {
    await _client.delete('/reminders/$id');
  }
}
