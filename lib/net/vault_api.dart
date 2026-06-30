import 'api_client.dart';

class KnowledgeNoteItem {
  KnowledgeNoteItem({
    required this.id,
    required this.title,
    required this.content,
    required this.tags,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String content;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory KnowledgeNoteItem.fromJson(Map<String, dynamic> json) {
    return KnowledgeNoteItem(
      id: json['id'].toString(),
      title: json['title']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      tags: (json['tags'] as List? ?? const []).map((e) => e.toString()).toList(),
      createdAt: DateTime.parse(json['createdAt'].toString()),
      updatedAt: DateTime.parse(json['updatedAt'].toString()),
    );
  }
}

class VaultAnswer {
  VaultAnswer({
    required this.answer,
    required this.matches,
  });

  final String answer;
  final List<KnowledgeNoteItem> matches;
}

class VaultApi {
  VaultApi({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<KnowledgeNoteItem>> listNotes({String query = ''}) async {
    final path = query.trim().isEmpty
        ? '/vault/notes'
        : '/vault/notes?q=${Uri.encodeQueryComponent(query.trim())}';
    final data = await _client.get(path);
    final notes = (data['notes'] as List? ?? const [])
        .map((item) => KnowledgeNoteItem.fromJson((item as Map).cast<String, dynamic>()))
        .toList();
    return notes;
  }

  Future<KnowledgeNoteItem> createNote({
    required String title,
    required String content,
    List<String> tags = const [],
  }) async {
    final data = await _client.post('/vault/notes', {
      'title': title,
      'content': content,
      'tags': tags,
    });
    return KnowledgeNoteItem.fromJson((data['note'] as Map).cast<String, dynamic>());
  }

  Future<void> deleteNote(String id) async {
    await _client.delete('/vault/notes/$id');
  }

  Future<VaultAnswer> askVault(String question) async {
    final data = await _client.post('/vault/ask', {
      'question': question,
    });
    final matches = (data['matches'] as List? ?? const [])
        .map((item) => KnowledgeNoteItem.fromJson((item as Map).cast<String, dynamic>()))
        .toList();
    return VaultAnswer(
      answer: data['answer']?.toString() ?? '',
      matches: matches,
    );
  }
}
