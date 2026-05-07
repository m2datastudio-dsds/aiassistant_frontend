import 'package:flutter/material.dart';

import '../net/api_client.dart';
import '../net/email_api.dart';
import '../storage/onboarding_store.dart';

class EmailThreadPlusScreen extends StatefulWidget {
  const EmailThreadPlusScreen({super.key, required this.threadId});

  final String threadId;

  @override
  State<EmailThreadPlusScreen> createState() => _EmailThreadPlusScreenState();
}

class _EmailThreadPlusScreenState extends State<EmailThreadPlusScreen> {
  final _emailApi = EmailApi();
  final _onboardingStore = OnboardingStore();
  final _instructions = TextEditingController();
  final _to = TextEditingController();
  final _subject = TextEditingController();
  final _body = TextEditingController();

  bool _loading = true;
  bool _draftLoading = false;
  bool _saveLoading = false;
  bool _sendLoading = false;
  String? _error;
  EmailThreadDetail? _thread;
  OnboardingProfile? _onboardingProfile;

  String _extractEmailAddress(String value) {
    final match = RegExp(r'<([^>]+)>').firstMatch(value);
    if (match != null) {
      return match.group(1)?.trim() ?? value.trim();
    }
    return value.trim();
  }

  String _displayContact(String? value) {
    final raw = (value ?? '').trim();
    if (raw.isEmpty) return 'Unknown sender';

    final match = RegExp(r'^(.*)<([^>]+)>$').firstMatch(raw);
    if (match != null) {
      final name = match.group(1)?.replaceAll('"', '').trim() ?? '';
      final email = match.group(2)?.trim() ?? raw;
      if (name.isNotEmpty) {
        return '$name <$email>';
      }
      return email;
    }

    return raw;
  }

  @override
  void initState() {
    super.initState();
    _loadOnboardingProfile();
    _load();
  }

  Future<void> _loadOnboardingProfile() async {
    final profile = await _onboardingStore.loadProfile();
    if (!mounted) return;
    setState(() => _onboardingProfile = profile);
  }

  @override
  void dispose() {
    _instructions.dispose();
    _to.dispose();
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final thread = await _emailApi.getThread(widget.threadId);
      if (!mounted) return;
      setState(() {
        _thread = thread;
        _subject.text = thread.subject;
        if (thread.messages.isNotEmpty) {
          final from = thread.messages.last.from ?? '';
          _to.text = _extractEmailAddress(from);
        }
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Failed to load thread');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _generateReply() async {
    setState(() {
      _draftLoading = true;
      _error = null;
    });
    try {
      final draft = await _emailApi.generateReplyDraft(
        threadId: widget.threadId,
        additionalInstructions: _instructions.text.trim(),
        onboardingProfile: _onboardingProfile,
      );
      if (!mounted) return;
      setState(() {
        _subject.text = draft.subject;
        _body.text = draft.body;
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Failed to generate reply');
    } finally {
      if (mounted) setState(() => _draftLoading = false);
    }
  }

  Future<void> _saveDraft() async {
    if (_body.text.trim().isEmpty) {
      setState(() => _error = 'Generate or type a reply body first');
      return;
    }
    setState(() {
      _saveLoading = true;
      _error = null;
    });
    try {
      await _emailApi.saveDraft(
        to: _to.text.trim(),
        subject: _subject.text.trim(),
        body: _body.text.trim(),
        threadId: widget.threadId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Draft saved to Gmail')));
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Failed to save draft');
    } finally {
      if (mounted) setState(() => _saveLoading = false);
    }
  }

  Future<void> _send() async {
    if (_body.text.trim().isEmpty) {
      setState(() => _error = 'Generate or type a reply body first');
      return;
    }
    setState(() {
      _sendLoading = true;
      _error = null;
    });
    try {
      await _emailApi.sendEmail(
        to: _to.text.trim(),
        subject: _subject.text.trim(),
        body: _body.text.trim(),
        threadId: widget.threadId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reply sent')));
      _load();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Failed to send reply');
    } finally {
      if (mounted) setState(() => _sendLoading = false);
    }
  }

  String _formatHeaderDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    return raw.trim();
  }

  Future<void> _toggleStar() async {
    final thread = _thread;
    if (thread == null || _loading) return;
    try {
      final updated = await _emailApi.updateThreadState(
        widget.threadId,
        starred: !thread.isStarred,
      );
      if (!mounted) return;
      setState(() => _thread = updated);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Failed to update star');
    }
  }

  Future<void> _toggleTrash() async {
    final thread = _thread;
    if (thread == null || _loading) return;
    try {
      final updated = await _emailApi.updateThreadState(
        widget.threadId,
        trashed: !thread.isInTrash,
      );
      if (!mounted) return;
      setState(() => _thread = updated);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Failed to update trash state');
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final maxW = width >= 900 ? 1120.0 : double.infinity;
    final theme = Theme.of(context);
    final thread = _thread;

    return Theme(
      data: theme.copyWith(
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFD9E2EF)),
          ),
        ),
        textTheme: theme.textTheme.apply(
          bodyColor: const Color(0xFF111827),
          displayColor: const Color(0xFF111827),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          labelStyle: TextStyle(color: Color(0xFF1F2937), fontSize: 16),
          hintStyle: TextStyle(color: Color(0xFF475569), fontSize: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: Color(0xFFCBD5E1)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: Color(0xFFCBD5E1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: Color(0xFF2563EB), width: 1.5),
          ),
        ),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            thread?.subject ?? 'Email Thread',
            style: theme.textTheme.titleLarge?.copyWith(
              color: const Color(0xFF111827),
              fontWeight: FontWeight.w800,
            ),
          ),
          actions: [
            if (thread != null)
              IconButton(
                tooltip: thread.isStarred ? 'Unstar' : 'Star',
                onPressed: _toggleStar,
                icon: Icon(
                  thread.isStarred ? Icons.star : Icons.star_border,
                  color: thread.isStarred ? const Color(0xFFEAB308) : null,
                ),
              ),
            if (thread != null)
              IconButton(
                tooltip: thread.isInTrash ? 'Restore' : 'Move to trash',
                onPressed: _toggleTrash,
                icon: Icon(
                  thread.isInTrash ? Icons.restore_from_trash_outlined : Icons.delete_outline,
                ),
              ),
            IconButton(
              tooltip: 'Refresh thread',
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: Container(
          color: const Color(0xFFF8FAFC),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxW),
              child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null && thread == null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(_error!, textAlign: TextAlign.center),
                            ),
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 96),
                        children: [
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Reply workspace',
                                    style: theme.textTheme.headlineSmall?.copyWith(
                                      color: const Color(0xFF111827),
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Generate a response, adjust the draft, and save or send without leaving the thread.',
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: const Color(0xFF1F2937),
                                      height: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  TextField(
                                    controller: _instructions,
                                    minLines: 2,
                                    maxLines: 4,
                                    decoration: const InputDecoration(
                                      labelText: 'Reply guidance',
                                      hintText: 'Optional instructions, like "be warm and brief"',
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  FilledButton.icon(
                                    onPressed: _draftLoading ? null : _generateReply,
                                    icon: const Icon(Icons.auto_awesome),
                                    label: Text(_draftLoading ? 'Generating...' : 'Generate reply'),
                                  ),
                                  const SizedBox(height: 18),
                                  TextField(
                                    controller: _to,
                                    decoration: const InputDecoration(labelText: 'To'),
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _subject,
                                    decoration: const InputDecoration(labelText: 'Subject'),
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _body,
                                    minLines: 8,
                                    maxLines: 14,
                                    decoration: const InputDecoration(labelText: 'Reply body'),
                                  ),
                                  const SizedBox(height: 16),
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 10,
                                    children: [
                                      OutlinedButton.icon(
                                        onPressed: _saveLoading || _sendLoading ? null : _saveDraft,
                                        icon: const Icon(Icons.save_outlined),
                                        label: Text(_saveLoading ? 'Saving...' : 'Save draft'),
                                      ),
                                      FilledButton.icon(
                                        onPressed: _sendLoading || _saveLoading ? null : _send,
                                        icon: const Icon(Icons.send_outlined),
                                        label: Text(_sendLoading ? 'Sending...' : 'Send'),
                                      ),
                                    ],
                                  ),
                                  if (_error != null) ...[
                                    const SizedBox(height: 12),
                                    Text(
                                      _error!,
                                      style: TextStyle(color: theme.colorScheme.error),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Conversation history',
                                    style: theme.textTheme.headlineSmall?.copyWith(
                                      color: const Color(0xFF111827),
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${thread?.messages.length ?? 0} messages in this thread',
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: const Color(0xFF1F2937),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...?thread?.messages.map(
                            (message) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFDBEAFE),
                                              borderRadius: BorderRadius.circular(14),
                                            ),
                                            child: const Icon(Icons.person_outline, color: Color(0xFF1D4ED8)),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  _displayContact(message.from),
                                                  style: theme.textTheme.titleMedium?.copyWith(
                                                    color: const Color(0xFF111827),
                                                    fontWeight: FontWeight.w800,
                                                    height: 1.3,
                                                  ),
                                                ),
                                                if ((message.to ?? '').isNotEmpty) ...[
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    'To: ${_displayContact(message.to)}',
                                                    style: theme.textTheme.bodyMedium?.copyWith(
                                                      color: const Color(0xFF475569),
                                                      height: 1.35,
                                                    ),
                                                  ),
                                                ],
                                                if (_formatHeaderDate(message.date).isNotEmpty) ...[
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    _formatHeaderDate(message.date),
                                                    style: theme.textTheme.bodySmall?.copyWith(
                                                      color: const Color(0xFF64748B),
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),
                                      SelectableText(
                                        message.body.trim().isEmpty ? '(empty message)' : message.body,
                                        style: theme.textTheme.bodyLarge?.copyWith(
                                          color: const Color(0xFF111827),
                                          height: 1.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
            ),
          ),
        ),
      ),
    );
  }
}
