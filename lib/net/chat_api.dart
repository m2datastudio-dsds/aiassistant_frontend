import 'api_client.dart';
import '../location/location_context.dart';
import '../storage/onboarding_store.dart';

class ConversationItem {
  ConversationItem({required this.id, required this.title, required this.updatedAt});
  final String id;
  final String? title;
  final DateTime updatedAt;

  factory ConversationItem.fromJson(Map<String, dynamic> json) {
    return ConversationItem(
      id: json['id'].toString(),
      title: json['title']?.toString(),
      updatedAt: DateTime.parse(json['updatedAt'].toString()),
    );
  }
}

class ChatMessage {
  ChatMessage({required this.id, required this.role, required this.content, required this.createdAt});
  final String id;
  final String role;
  final String content;
  final DateTime createdAt;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'].toString(),
      role: json['role'].toString(),
      content: json['content'].toString(),
      createdAt: DateTime.parse(json['createdAt'].toString()),
    );
  }
}

class ConversationDetail {
  ConversationDetail({required this.id, this.title, required this.messages});
  final String id;
  final String? title;
  final List<ChatMessage> messages;
}

class FavoriteItem {
  FavoriteItem({
    required this.id,
    required this.conversationId,
    required this.messageId,
    required this.kind,
    required this.title,
    required this.content,
    required this.updatedAt,
  });

  final String id;
  final String conversationId;
  final String messageId;
  final String kind;
  final String title;
  final String content;
  final DateTime updatedAt;

  factory FavoriteItem.fromJson(Map<String, dynamic> json) {
    return FavoriteItem(
      id: json['id'].toString(),
      conversationId: json['conversationId'].toString(),
      messageId: json['messageId'].toString(),
      kind: json['kind'].toString(),
      title: json['title'].toString(),
      content: json['content'].toString(),
      updatedAt: DateTime.parse(json['updatedAt'].toString()),
    );
  }
}

class OnboardingPlanRequest {
  OnboardingPlanRequest({
    required this.role,
    required this.primaryGoal,
    required this.experienceLevel,
    required this.priorities,
  });

  final String role;
  final String primaryGoal;
  final String experienceLevel;
  final List<String> priorities;
}

class ChatApi {
  ChatApi({ApiClient? client}) : _client = client ?? ApiClient();
  final ApiClient _client;

  Future<List<ConversationItem>> listConversations({String? query}) async {
    final q = query?.trim() ?? '';
    final path = q.isEmpty ? '/chat/conversations' : '/chat/conversations?q=${Uri.encodeQueryComponent(q)}';
    final data = await _client.get(path);
    final list = (data['conversations'] as List? ?? const []).cast<dynamic>();
    return list.map((e) => ConversationItem.fromJson((e as Map).cast<String, dynamic>())).toList();
  }

  Future<ConversationDetail> getConversation(String id) async {
    final data = await _client.get('/chat/conversations/$id');
    final c = (data['conversation'] as Map).cast<String, dynamic>();
    final msgs = (c['messages'] as List? ?? const []).cast<dynamic>();
    return ConversationDetail(
      id: c['id'].toString(),
      title: c['title']?.toString(),
      messages: msgs.map((e) => ChatMessage.fromJson((e as Map).cast<String, dynamic>())).toList(),
    );
  }

  Future<List<FavoriteItem>> listFavorites() async {
    final data = await _client.get('/chat/favorites');
    final list = (data['favorites'] as List? ?? const []).cast<dynamic>();
    return list
        .map((e) => FavoriteItem.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<FavoriteItem> createFavorite({
    required String conversationId,
    required String messageId,
  }) async {
    final data = await _client.post('/chat/favorites', {
      'conversationId': conversationId,
      'messageId': messageId,
    });
    return FavoriteItem.fromJson(
      (data['favorite'] as Map).cast<String, dynamic>(),
    );
  }

  Future<void> deleteFavorite(String favoriteId) async {
    await _client.delete('/chat/favorites/$favoriteId');
  }

  Future<ConversationItem> updateConversationTitle({
    required String conversationId,
    required String title,
  }) async {
    final data = await _client.post('/chat/conversations/$conversationId/title', {
      'title': title,
    });
    return ConversationItem.fromJson(
      (data['conversation'] as Map).cast<String, dynamic>(),
    );
  }

  Future<void> deleteConversation(String conversationId) async {
    await _client.delete('/chat/conversations/$conversationId');
  }

  Future<(String? conversationId, ChatMessage userMessage, ChatMessage assistantMessage)> sendMessage({
    String? conversationId,
    required String message,
    String? title,
    String? preferredLanguage,
    bool incognito = false,
    List<ChatMessage>? history,
    OnboardingProfile? onboardingProfile,
    UserLocationContext? locationContext,
  }) async {
    final data = await _client.post('/chat/messages', {
      if (conversationId != null) 'conversationId': conversationId,
      'message': message,
      if (title != null) 'title': title,
      if (preferredLanguage != null) 'preferredLanguage': preferredLanguage,
      if (onboardingProfile != null) 'onboardingProfile': onboardingProfile.toJson(),
      if (locationContext != null) 'locationContext': locationContext.toJson(),
      if (incognito) 'incognito': true,
      if (incognito && history != null)
        'history': history
            .where((message) => message.role == 'USER' || message.role == 'ASSISTANT')
            .map((message) => {
                  'role': message.role,
                  'content': message.content,
                })
            .toList(),
    });
    final cid = data['conversationId']?.toString();
    final um = ChatMessage.fromJson((data['message'] as Map).cast<String, dynamic>());
    final am = ChatMessage.fromJson((data['reply'] as Map).cast<String, dynamic>());
    return (cid, um, am);
  }

  Future<ChatMessage> regenerateResponse({
    required String conversationId,
    String? assistantMessageId,
    String? preferredLanguage,
    OnboardingProfile? onboardingProfile,
    UserLocationContext? locationContext,
  }) async {
    final data = await _client.post('/chat/messages/regenerate', {
      'conversationId': conversationId,
      if (assistantMessageId != null) 'assistantMessageId': assistantMessageId,
      if (preferredLanguage != null) 'preferredLanguage': preferredLanguage,
      if (onboardingProfile != null) 'onboardingProfile': onboardingProfile.toJson(),
      if (locationContext != null) 'locationContext': locationContext.toJson(),
    });
    final reply = (data['reply'] as Map).cast<String, dynamic>();
    return ChatMessage.fromJson(reply);
  }

  Future<(String conversationId, ChatMessage userMessage, ChatMessage assistantMessage)> editAndResend({
    required String conversationId,
    required String messageId,
    required String message,
    String? preferredLanguage,
    OnboardingProfile? onboardingProfile,
    UserLocationContext? locationContext,
  }) async {
    final data = await _client.post('/chat/messages/edit-resend', {
      'conversationId': conversationId,
      'messageId': messageId,
      'message': message,
      if (preferredLanguage != null) 'preferredLanguage': preferredLanguage,
      if (onboardingProfile != null) 'onboardingProfile': onboardingProfile.toJson(),
      if (locationContext != null) 'locationContext': locationContext.toJson(),
    });
    final cid = data['conversationId'].toString();
    final um = ChatMessage.fromJson((data['message'] as Map).cast<String, dynamic>());
    final am = ChatMessage.fromJson((data['reply'] as Map).cast<String, dynamic>());
    return (cid, um, am);
  }

  Future<(String? conversationId, ChatMessage userMessage, ChatMessage assistantMessage)> sendQuickAction({
    String? conversationId,
    required String action,
    String text = '',
    String? preferredLanguage,
    bool incognito = false,
    List<ChatMessage>? history,
    OnboardingProfile? onboardingProfile,
    UserLocationContext? locationContext,
  }) async {
    final data = await _client.post('/chat/quick-actions', {
      if (conversationId != null) 'conversationId': conversationId,
      'action': action,
      if (text.trim().isNotEmpty) 'text': text.trim(),
      if (preferredLanguage != null) 'preferredLanguage': preferredLanguage,
      if (onboardingProfile != null) 'onboardingProfile': onboardingProfile.toJson(),
      if (locationContext != null) 'locationContext': locationContext.toJson(),
      if (incognito) 'incognito': true,
      if (incognito && history != null)
        'history': history
            .where((message) => message.role == 'USER' || message.role == 'ASSISTANT')
            .map((message) => {
                  'role': message.role,
                  'content': message.content,
                })
            .toList(),
    });
    final cid = data['conversationId']?.toString();
    final um = ChatMessage.fromJson((data['message'] as Map).cast<String, dynamic>());
    final am = ChatMessage.fromJson((data['reply'] as Map).cast<String, dynamic>());
    return (cid, um, am);
  }

  Future<String> generateOnboardingPlan({
    required OnboardingPlanRequest request,
    String? preferredLanguage,
  }) async {
    final data = await _client.post('/chat/onboarding', {
      'role': request.role,
      'primaryGoal': request.primaryGoal,
      'experienceLevel': request.experienceLevel,
      'priorities': request.priorities,
      if (preferredLanguage != null) 'preferredLanguage': preferredLanguage,
    });
    return data['plan']?.toString() ?? '';
  }
}

