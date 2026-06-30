import 'package:flutter/material.dart';

import '../net/api_client.dart';
import '../net/vault_api.dart';

class KnowledgeVaultScreen extends StatefulWidget {
  const KnowledgeVaultScreen({super.key});

  @override
  State<KnowledgeVaultScreen> createState() => _KnowledgeVaultScreenState();
}

class _KnowledgeVaultScreenState extends State<KnowledgeVaultScreen> {
  final _api = VaultApi();
  final _search = TextEditingController();
  final _ask = TextEditingController();

  bool _loading = true;
  bool _asking = false;
  String? _error;
  String? _answer;
  List<KnowledgeNoteItem> _notes = const [];
  List<KnowledgeNoteItem> _matches = const [];

  @override
  void initState() {
    super.initState();
    _search.addListener(_handleSearchChanged);
    _load();
  }

  @override
  void dispose() {
    _search.removeListener(_handleSearchChanged);
    _search.dispose();
    _ask.dispose();
    super.dispose();
  }

  void _handleSearchChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _load({String query = ''}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final notes = await _api.listNotes(query: query);
      if (!mounted) return;
      setState(() => _notes = notes);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Failed to load vault notes');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _clearSearch() {
    _search.clear();
    _load();
  }

  void _clearAskResults() {
    setState(() {
      _ask.clear();
      _answer = null;
      _matches = const [];
    });
  }

  Future<void> _addNote() async {
    final title = TextEditingController();
    final content = TextEditingController();
    final tags = TextEditingController();
    String? error;

    final draft = await showDialog<_VaultNoteDraft>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add vault note'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: content,
                  minLines: 5,
                  maxLines: 8,
                  decoration: const InputDecoration(labelText: 'Note content'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: tags,
                  decoration: const InputDecoration(
                    labelText: 'Tags',
                    hintText: 'comma,separated,tags',
                  ),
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
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (title.text.trim().isEmpty || content.text.trim().isEmpty) {
                  setDialogState(() => error = 'Title and note content are required');
                  return;
                }
                Navigator.of(context).pop(
                  _VaultNoteDraft(
                    title: title.text.trim(),
                    content: content.text.trim(),
                    tags: tags.text
                        .split(',')
                        .map((item) => item.trim())
                        .where((item) => item.isNotEmpty)
                        .toList(),
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    title.dispose();
    content.dispose();
    tags.dispose();

    if (draft != null && mounted) {
      try {
        await _api.createNote(
          title: draft.title,
          content: draft.content,
          tags: draft.tags,
        );
      } on ApiException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
        return;
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save note')),
        );
        return;
      }

      await _load(query: _search.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vault note saved')),
      );
    }
  }

  Future<void> _delete(KnowledgeNoteItem note) async {
    try {
      await _api.deleteNote(note.id);
      if (!mounted) return;
      await _load(query: _search.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vault note deleted')),
      );
    } on ApiException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to delete vault note')),
      );
    }
  }

  Future<void> _askVault() async {
    final question = _ask.text.trim();
    if (question.isEmpty) return;
    setState(() {
      _asking = true;
      _answer = null;
      _matches = const [];
    });
    try {
      final result = await _api.askVault(question);
      if (!mounted) return;
      setState(() {
        _answer = result.answer;
        _matches = result.matches;
      });
    } on ApiException catch (e) {
      setState(() => _answer = e.message);
    } catch (_) {
      setState(() => _answer = 'Failed to retrieve from vault');
    } finally {
      if (mounted) setState(() => _asking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Personal Knowledge Vault'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => _load(query: _search.text.trim()),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addNote,
        icon: const Icon(Icons.note_add_outlined),
        label: const Text('Add note'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_error!, textAlign: TextAlign.center),
                ))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Secure personal notes with AI retrieval',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _search,
                              textInputAction: TextInputAction.search,
                              onSubmitted: (_) => _load(query: _search.text.trim()),
                              decoration: InputDecoration(
                                hintText: 'Search notes',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (_search.text.trim().isNotEmpty)
                                      IconButton(
                                        tooltip: 'Clear search',
                                        onPressed: _clearSearch,
                                        icon: const Icon(Icons.close),
                                      ),
                                    IconButton(
                                      onPressed: () => _load(query: _search.text.trim()),
                                      icon: const Icon(Icons.arrow_forward),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _ask,
                              minLines: 2,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                hintText: 'Ask AI to retrieve from your notes',
                              ),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: _asking ? null : _askVault,
                              icon: _asking
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.auto_awesome),
                              label: const Text('Ask vault'),
                            ),
                            if ((_answer ?? '').isNotEmpty) ...[
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'Vault answer',
                                      style: TextStyle(fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _clearAskResults,
                                    child: const Text('Clear results'),
                                  ),
                                ],
                              ),
                              Text(
                                _answer!,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (_matches.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Matched notes',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      ..._matches.map((note) => _VaultNoteCard(
                            note: note,
                            onDelete: () => _delete(note),
                          )),
                    ],
                    const SizedBox(height: 16),
                    const Text(
                      'All notes',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    if (_notes.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('No vault notes yet. Add your first note to start using the vault.'),
                        ),
                      )
                    else
                      ..._notes.map((note) => _VaultNoteCard(
                            note: note,
                            onDelete: () => _delete(note),
                          )),
                  ],
                ),
    );
  }
}

class _VaultNoteDraft {
  const _VaultNoteDraft({
    required this.title,
    required this.content,
    required this.tags,
  });

  final String title;
  final String content;
  final List<String> tags;
}

class _VaultNoteCard extends StatelessWidget {
  const _VaultNoteCard({
    required this.note,
    required this.onDelete,
  });

  final KnowledgeNoteItem note;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      note.title,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete note',
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
              if (note.tags.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: note.tags
                      .map((tag) => Chip(label: Text(tag)))
                      .toList(),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                note.content,
                style: const TextStyle(height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
