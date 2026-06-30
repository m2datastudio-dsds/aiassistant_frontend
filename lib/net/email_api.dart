import 'api_client.dart';
import '../storage/onboarding_store.dart';

class GmailStatus {
  GmailStatus({required this.connected, this.accountId, this.email, this.updatedAt});

  final bool connected;
  final String? accountId;
  final String? email;
  final DateTime? updatedAt;

  factory GmailStatus.fromJson(Map<String, dynamic> json) {
    final account = json['account'];
    return GmailStatus(
      connected: json['connected'] == true,
      accountId: account is Map ? account['id']?.toString() : null,
      email: account is Map ? account['email']?.toString() : null,
      updatedAt: account is Map && account['updatedAt'] != null
          ? DateTime.tryParse(account['updatedAt'].toString())
          : null,
    );
  }
}

class EmailThreadSummary {
  EmailThreadSummary({
    required this.id,
    required this.subject,
    required this.snippet,
    required this.participants,
    required this.messageCount,
    required this.isStarred,
    required this.isInTrash,
    required this.isUnread,
    this.triagePriority,
    this.triageReason,
    this.triageScore,
    this.lastMessageAt,
  });

  final String id;
  final String subject;
  final String snippet;
  final List<String> participants;
  final int messageCount;
  final bool isStarred;
  final bool isInTrash;
  final bool isUnread;
  final String? triagePriority;
  final String? triageReason;
  final int? triageScore;
  final DateTime? lastMessageAt;

  factory EmailThreadSummary.fromJson(Map<String, dynamic> json) {
    final participants = (json['participants'] as List? ?? const [])
        .map((item) => item.toString())
        .toList();
    return EmailThreadSummary(
      id: json['id'].toString(),
      subject: json['subject']?.toString() ?? '(no subject)',
      snippet: json['snippet']?.toString() ?? '',
      participants: participants,
      messageCount: (json['messageCount'] as num?)?.toInt() ?? 0,
      isStarred: json['isStarred'] == true,
      isInTrash: json['isInTrash'] == true,
      isUnread: json['isUnread'] == true,
      triagePriority: json['triagePriority']?.toString(),
      triageReason: json['triageReason']?.toString(),
      triageScore: (json['triageScore'] as num?)?.toInt(),
      lastMessageAt: json['lastMessageAt'] != null
          ? DateTime.tryParse(json['lastMessageAt'].toString())
          : null,
    );
  }
}

class EmailMessageItem {
  EmailMessageItem({
    required this.id,
    required this.from,
    required this.to,
    required this.subject,
    required this.body,
    this.date,
  });

  final String id;
  final String? from;
  final String? to;
  final String? subject;
  final String body;
  final String? date;

  factory EmailMessageItem.fromJson(Map<String, dynamic> json) {
    return EmailMessageItem(
      id: json['id'].toString(),
      from: json['from']?.toString(),
      to: json['to']?.toString(),
      subject: json['subject']?.toString(),
      body: json['body']?.toString() ?? json['snippet']?.toString() ?? '',
      date: json['date']?.toString(),
    );
  }
}

class EmailThreadDetail {
  EmailThreadDetail({
    required this.id,
    required this.subject,
    required this.isStarred,
    required this.isInTrash,
    required this.messages,
  });

  final String id;
  final String subject;
  final bool isStarred;
  final bool isInTrash;
  final List<EmailMessageItem> messages;

  factory EmailThreadDetail.fromJson(Map<String, dynamic> json) {
    final messages = (json['messages'] as List? ?? const [])
        .map((item) => EmailMessageItem.fromJson((item as Map).cast<String, dynamic>()))
        .toList();
    return EmailThreadDetail(
      id: json['id'].toString(),
      subject: json['subject']?.toString() ?? '(no subject)',
      isStarred: json['isStarred'] == true,
      isInTrash: json['isInTrash'] == true,
      messages: messages,
    );
  }
}

class EmailDraft {
  EmailDraft({required this.subject, required this.body, required this.to});

  final String subject;
  final String body;
  final List<String> to;

  factory EmailDraft.fromJson(Map<String, dynamic> json) {
    return EmailDraft(
      subject: json['subject']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      to: (json['to'] as List? ?? const []).map((item) => item.toString()).toList(),
    );
  }
}

class EmailDraftSummary {
  EmailDraftSummary({
    required this.id,
    required this.subject,
    required this.to,
    required this.snippet,
    required this.body,
    this.messageId,
    this.threadId,
    this.lastMessageAt,
  });

  final String id;
  final String subject;
  final String to;
  final String snippet;
  final String body;
  final String? messageId;
  final String? threadId;
  final DateTime? lastMessageAt;

  factory EmailDraftSummary.fromJson(Map<String, dynamic> json) {
    return EmailDraftSummary(
      id: json['id'].toString(),
      subject: json['subject']?.toString() ?? '(no subject)',
      to: json['to']?.toString() ?? '',
      snippet: json['snippet']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      messageId: json['messageId']?.toString(),
      threadId: json['threadId']?.toString(),
      lastMessageAt: json['lastMessageAt'] != null
          ? DateTime.tryParse(json['lastMessageAt'].toString())
          : null,
    );
  }
}

class EmailThreadsPage {
  EmailThreadsPage({
    required this.threads,
    required this.nextPageToken,
    required this.resultSizeEstimate,
  });

  final List<EmailThreadSummary> threads;
  final String? nextPageToken;
  final int resultSizeEstimate;
}

class EmailApi {
  EmailApi({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<GmailStatus> getStatus() async {
    final data = await _client.get('/email/status');
    return GmailStatus.fromJson(data);
  }

  Future<String> getConnectUrl() async {
    final data = await _client.get('/email/connect-url');
    return data['url']?.toString() ?? '';
  }

  Future<void> disconnect() async {
    await _client.delete('/email/status');
  }

  Future<EmailThreadsPage> listThreads({
    int maxResults = 20,
    String query = '',
    String? pageToken,
    bool triage = false,
  }) async {
    final params = <String>[
      'maxResults=$maxResults',
      if (query.trim().isNotEmpty) 'q=${Uri.encodeQueryComponent(query.trim())}',
      if (pageToken != null && pageToken.isNotEmpty)
        'pageToken=${Uri.encodeQueryComponent(pageToken)}',
      if (triage) 'triage=true',
    ].join('&');
    final data = await _client.get('/email/threads?$params');
    final threads = (data['threads'] as List? ?? const [])
        .map((item) => EmailThreadSummary.fromJson((item as Map).cast<String, dynamic>()))
        .toList();
    return EmailThreadsPage(
      threads: threads,
      nextPageToken: data['nextPageToken']?.toString(),
      resultSizeEstimate: (data['resultSizeEstimate'] as num?)?.toInt() ?? threads.length,
    );
  }

  Future<EmailThreadDetail> getThread(String threadId) async {
    final data = await _client.get('/email/threads/$threadId');
    return EmailThreadDetail.fromJson((data['thread'] as Map).cast<String, dynamic>());
  }

  Future<EmailThreadDetail> updateThreadState(
    String threadId, {
    bool? starred,
    bool? trashed,
  }) async {
    final body = <String, dynamic>{
      if (starred != null) 'starred': starred,
      if (trashed != null) 'trashed': trashed,
    };
    final data = await _client.post('/email/threads/$threadId/state', body);
    return EmailThreadDetail.fromJson((data['thread'] as Map).cast<String, dynamic>());
  }

  Future<List<EmailDraftSummary>> listDrafts() async {
    final data = await _client.get('/email/drafts');
    return (data['drafts'] as List? ?? const [])
        .map((item) => EmailDraftSummary.fromJson((item as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<EmailDraft> generateReplyDraft({
    required String threadId,
    String tone = 'professional',
    String additionalInstructions = '',
    OnboardingProfile? onboardingProfile,
  }) async {
    final data = await _client.post('/email/drafts/reply', {
      'threadId': threadId,
      'tone': tone,
      if (additionalInstructions.trim().isNotEmpty)
        'additionalInstructions': additionalInstructions.trim(),
      if (onboardingProfile != null) 'onboardingProfile': onboardingProfile.toJson(),
    });
    return EmailDraft.fromJson((data['draft'] as Map).cast<String, dynamic>());
  }

  Future<EmailDraft> generateComposeDraft({
    required String context,
    String subject = '',
    Object? to = const [],
    String tone = 'professional',
    OnboardingProfile? onboardingProfile,
  }) async {
    final data = await _client.post('/email/drafts/compose', {
      'context': context,
      'subject': subject,
      'to': to,
      'tone': tone,
      if (onboardingProfile != null) 'onboardingProfile': onboardingProfile.toJson(),
    });
    return EmailDraft.fromJson((data['draft'] as Map).cast<String, dynamic>());
  }

  Future<void> saveDraft({
    required Object to,
    required String subject,
    required String body,
    String? threadId,
  }) async {
    await _client.post('/email/drafts/save', {
      'to': to,
      'subject': subject,
      'body': body,
      if (threadId != null && threadId.isNotEmpty) 'threadId': threadId,
    });
  }

  Future<void> sendEmail({
    required Object to,
    required String subject,
    required String body,
    String? threadId,
  }) async {
    await _client.post('/email/messages/send', {
      'to': to,
      'subject': subject,
      'body': body,
      if (threadId != null && threadId.isNotEmpty) 'threadId': threadId,
    });
  }
}
