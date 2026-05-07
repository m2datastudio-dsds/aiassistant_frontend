import 'package:flutter/material.dart';

import '../net/api_client.dart';
import '../net/email_api.dart';
import '../storage/onboarding_store.dart';
import '../ui/responsive.dart';

class EmailThreadScreen extends StatefulWidget {
  const EmailThreadScreen({super.key, required this.threadId});

  final String threadId;

  @override
  State<EmailThreadScreen> createState() => _EmailThreadScreenState();
}

class _EmailThreadScreenState extends State<EmailThreadScreen> {
  final _emailApi = EmailApi();
  final _onboardingStore = OnboardingStore();
  final _instructions = TextEditingController();

  bool _loading = true;
  bool _draftLoading = false;
  String? _error;
  EmailThreadDetail? _thread;
  EmailDraft? _draft;
  OnboardingProfile? _onboardingProfile;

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
      setState(() => _thread = thread);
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
      setState(() => _draft = draft);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Failed to generate reply');
    } finally {
      if (mounted) setState(() => _draftLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxW = Responsive.maxContentWidth(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_thread?.subject ?? 'Email Thread'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxW),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null && _thread == null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(_error!, textAlign: TextAlign.center),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'AI Reply Assistant',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _instructions,
                                  minLines: 2,
                                  maxLines: 4,
                                  decoration: const InputDecoration(
                                    hintText: 'Optional instructions, like "be warm and brief"',
                                  ),
                                ),
                                const SizedBox(height: 12),
                                FilledButton.icon(
                                  onPressed: _draftLoading ? null : _generateReply,
                                  icon: _draftLoading
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Icon(Icons.auto_awesome),
                                  label: const Text('Generate reply'),
                                ),
                                if (_draft != null) ...[
                                  const SizedBox(height: 16),
                                  SelectableText(_draft!.body),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (_error != null && _thread != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: TextStyle(color: Theme.of(context).colorScheme.error),
                          ),
                        ],
                        const SizedBox(height: 12),
                        ...?_thread?.messages.map(
                          (message) => Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _displayContact(message.from),
                                    style: Theme.of(context).textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 4),
                                  if ((message.to ?? '').isNotEmpty)
                                    Text(
                                      'To: ${_displayContact(message.to)}',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  if ((message.date ?? '').isNotEmpty)
                                    Text(
                                      message.date!,
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  const SizedBox(height: 12),
                                  SelectableText(
                                    message.body.trim().isEmpty ? '(empty message)' : message.body,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }
}
