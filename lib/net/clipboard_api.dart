import 'api_client.dart';

class ClipboardActionSuggestion {
  ClipboardActionSuggestion({
    required this.label,
    required this.action,
    required this.icon,
    required this.target,
  });

  final String label;
  final String action;
  final String icon;
  final String target;

  factory ClipboardActionSuggestion.fromJson(Map<String, dynamic> json) {
    return ClipboardActionSuggestion(
      label: json['label']?.toString() ?? 'Ask AI',
      action: json['action']?.toString() ?? 'ask_ai',
      icon: json['icon']?.toString() ?? 'auto_awesome',
      target: json['target']?.toString() ?? 'chat',
    );
  }
}

class ClipboardAnalysis {
  ClipboardAnalysis({
    required this.text,
    required this.type,
    required this.headline,
    required this.preview,
    required this.suggestions,
    required this.actions,
    required this.aiRefined,
  });

  final String text;
  final String type;
  final String headline;
  final String preview;
  final List<String> suggestions;
  final List<ClipboardActionSuggestion> actions;
  final bool aiRefined;

  factory ClipboardAnalysis.fromJson(Map<String, dynamic> json, String text) {
    final actionsJson = (json['actions'] as List? ?? const []).cast<dynamic>();
    final suggestionsJson = (json['suggestions'] as List? ?? const []).cast<dynamic>();
    return ClipboardAnalysis(
      text: text,
      type: json['type']?.toString() ?? 'general',
      headline: json['headline']?.toString() ?? 'Copied text is ready for AI help.',
      preview: json['preview']?.toString() ?? text,
      suggestions: suggestionsJson.map((item) => item.toString()).toList(),
      actions: actionsJson
          .map((item) => ClipboardActionSuggestion.fromJson((item as Map).cast<String, dynamic>()))
          .toList(),
      aiRefined: json['aiRefined'] == true,
    );
  }
}

class ClipboardApi {
  ClipboardApi({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<ClipboardAnalysis> analyze(String text) async {
    final data = await _client.post('/clipboard/analyze', {'text': text});
    return ClipboardAnalysis.fromJson(data, text);
  }
}